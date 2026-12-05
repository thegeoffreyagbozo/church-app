#!/usr/bin/env bash
# Builds a church's Android app (32- and 64-bit ARM), checks it, and publishes it to the
# church's download site on Cloudflare R2, with version.json and a QR code.
#   apps/mobile/tool/release_android.sh <church-slug> [--dry-run]
# --dry-run builds and checks everything, then prints the uploads instead of making them.
set -euo pipefail

slug=${1:?usage: release_android.sh <church-slug> [--dry-run]}
dry=${2:-}
root=$(cd "$(dirname "$0")/../../.." && pwd)
church=$root/churches/$slug
mobile=$root/apps/mobile

fail() {
  echo "release: $*" >&2
  exit 1
}
need() { command -v "$1" >/dev/null || fail "missing $1 ($2)"; }
need jq "sudo apt install jq"
need qrencode "sudo apt install qrencode"
need curl "sudo apt install curl"
need unzip "sudo apt install unzip"
need npx "install Node.js 20 or later"
need flutter "install Flutter 3.47.7"
# The newest stable Android build-tools (not a release candidate).
tools=$(find "${ANDROID_HOME:-$HOME/Android/Sdk}/build-tools" -mindepth 1 -maxdepth 1 -type d \
  -not -name '*-rc*' 2>/dev/null | sort -V | tail -1)
[ -n "$tools" ] && [ -x "$tools/apksigner" ] && [ -x "$tools/aapt2" ] ||
  fail "missing Android build-tools (apksigner, aapt2)"

for f in church.json release.json android/key.properties android/upload-key.sha256; do
  [ -f "$church/$f" ] || fail "missing $church/$f"
done
bucket=$(jq -er .bucket "$church/release.json")
base=$(jq -er .baseUrl "$church/release.json")
base=${base%/}
name=$(jq -er .apkName "$church/release.json")
content_config=$root/$(jq -er .contentConfig "$church/release.json")
store=$(jq -r '.storeUrl // empty' "$church/release.json")
label=$(jq -er .APP_NAME "$church/church.json")
update_url=$(jq -r '.UPDATE_URL // empty' "$church/church.json")
[ "$update_url" = "$base/version.json" ] || fail "church.json UPDATE_URL must be $base/version.json"
[ -f "$content_config" ] || fail "missing $content_config"

pub=$(sed -n 's/^version: *//p' "$mobile/pubspec.yaml")
version=${pub%+*}
build=${pub#*+}
[[ $build =~ ^[0-9]+$ ]] || fail "pubspec.yaml version needs a +build number"

# 1. The build number must go up, or phones won't take the update.
live=$(curl -fsS "$base/version.json?t=$(date +%s)" 2>/dev/null || true)
if [ -n "$live" ]; then
  live_build=$(jq -r .build <<<"$live")
  [ "$build" -gt "$live_build" ] ||
    fail "build $build is not above the live build $live_build: raise it in pubspec.yaml"
  echo "Live: build $live_build. Releasing $version ($build)."
else
  echo "No live version.json: first release, $version ($build)."
fi

# 2. Build the hymn book, the branding and the APK.
cd "$mobile"
dart run content_db:build_content_db --config "$content_config" --out assets/content/content.db
dart run tool/church_branding.dart "$church"
flutter build apk --release --target-platform android-arm,android-arm64 \
  --dart-define-from-file="$church/church.json"
apk=$mobile/build/app/outputs/flutter-apk/app-release.apk

# 3. Check it.
want=$(tr -d ':\n ' <"$church/android/upload-key.sha256" | tr 'A-F' 'a-f')
got=$("$tools/apksigner" verify --print-certs "$apk" |
  sed -n 's/^Signer #1 certificate SHA-256 digest: //p')
[ "$got" = "$want" ] || fail "the APK is not signed with the church key"
badging=$("$tools/aapt2" dump badging "$apk")
grep -q "versionCode='$build'" <<<"$badging" || fail "versionCode is not $build"
grep -q "versionName='$version'" <<<"$badging" || fail "versionName is not $version"
grep -qx "native-code: 'arm64-v8a' 'armeabi-v7a'" <<<"$badging" ||
  fail "the APK must hold arm64-v8a and armeabi-v7a only"
grep -q "uses-permission: name='android.permission.INTERNET'" <<<"$badging" ||
  fail "no internet permission: the update notice can't work"
# Listed to a variable first: with pipefail, grep -q stopping early would fail unzip.
listing=$(unzip -l "$apk")
if grep -q 'assets/content/music/' <<<"$listing"; then
  fail "scanned music found in the APK (ADR 0013)"
fi
echo "Checked: church key, $version ($build), 32- and 64-bit, no scanned music, $(du -h "$apk" | cut -f1)."

# 4. Keep a copy, then upload: versioned file, version.json, then the stable name.
versioned=$name-$version-$build.apk
mkdir -p "$church/release"
cp "$apk" "$church/release/$versioned"
jq -n --arg v "$version" --argjson b "$build" --arg apk "$base/$versioned" --arg store "$store" \
  '{version: $v, build: $b, apkUrl: $apk, storeUrl: (if $store == "" then null else $store end)}' \
  >"$church/release/version.json"
disposition="attachment; filename=\"$label.apk\""
put() { # key file content-type [content-disposition]
  local args=(r2 object put "$bucket/$1" --file "$2" --content-type "$3"
    --cache-control "max-age=300" --remote)
  [ -n "${4:-}" ] && args+=(--content-disposition "$4")
  if [ "$dry" = --dry-run ]; then
    echo "would run: npx wrangler@4 ${args[*]}"
  else
    npx --yes wrangler@4 "${args[@]}"
  fi
}
put "$versioned" "$church/release/$versioned" application/vnd.android.package-archive "$disposition"
put version.json "$church/release/version.json" application/json
put "$name.apk" "$church/release/$versioned" application/vnd.android.package-archive "$disposition"

# 5. Read it back.
if [ "$dry" != --dry-run ]; then
  curl -fsS "$base/version.json?t=$(date +%s)" | jq -e --argjson b "$build" '.build == $b' >/dev/null ||
    fail "the live version.json does not show build $build"
  headers=$(curl -fsSI "$base/$name.apk?t=$(date +%s)")
  grep -qi '^content-type: application/vnd.android.package-archive' <<<"$headers" ||
    fail "$name.apk has the wrong content type"
  size=$(stat -c %s "$church/release/$versioned")
  grep -qi "^content-length: $size" <<<"$headers" || fail "$name.apk is not the file just built"
  echo "Live: $base/$name.apk ($version, build $build)."
fi

# 6. The QR code for the stable link.
qrencode -s 12 -m 4 -o "$church/release/qr.png" "$base/$name.apk"
qrencode -t SVG -m 4 -o "$church/release/qr.svg" "$base/$name.apk"
echo "QR code: $church/release/qr.png and qr.svg -> $base/$name.apk"
