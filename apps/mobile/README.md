# apps/mobile: the congregation app

Piece 1 is the hymn book and readings, fully offline (ADR 0009). The app opens a hymn book
database built by `packages/content_db` and bundled as an asset.

## Run it

1. Build the hymn book once, and again whenever the content changes. From the repo root:

   ```bash
   (cd packages/content_db && dart run build_runner build --delete-conflicting-outputs)
   dart run content_db:build_content_db --config config/dev.json \
     --out apps/mobile/assets/content/content.db
   ```

   Without a Supabase project, use the public-domain sample instead:
   `--from-json packages/content_db/test/fixtures/sample_content.json`. The file is
   git-ignored because it is church content. Notation files (drawn music, ADR 0012) go into
   Supabase with the importer's `--notation` (`packages/content_import/README.md`); the
   build bundles them into `content.db`, and the build line says how many hymns have it.
2. Run with a church settings file (name, package ID and colours) and the
   environment config:

   ```bash
   cd apps/mobile
   flutter run --dart-define-from-file=../../churches/example/church.json \
     --dart-define-from-file=../../config/dev.json
   ```

## Build a church's Android app

For a church with a folder in `churches/` (see `churches/README.md`), from `apps/mobile`.
The app includes `packages/notation`, which builds Verovio from source with the Android NDK
on the first build (several minutes per phone type).

1. Build the hymn book from the church's content, as in "Run it".
2. Make the launcher icons, the launch screen and the logo on Home
   (`assets/content/church_logo.png`, git-ignored):
   `dart run tool/church_branding.dart ../../churches/<slug>`.
3. Once per church, make its release key in `churches/<slug>/android/` and back it up
   privately. Every update must be signed with this key, or phones won't install it over
   the old one.

   ```bash
   keytool -genkeypair -keystore upload-keystore.jks -storetype PKCS12 -alias upload \
     -keyalg RSA -keysize 2048 -validity 10000
   ```

   Beside it, `key.properties` names the key and its password (the same password twice):

   ```properties
   storePassword=...
   keyPassword=...
   keyAlias=upload
   storeFile=upload-keystore.jks
   ```

4. For a church that publishes its own download instead of a store, set `UPDATE_URL` in
   `church.json` to the site's `version.json` (e.g. `https://get.example.org/version.json`):
   copies of the app not installed from Google Play then offer newer builds on Home. Leave it
   empty to turn the check off.
5. Build one install file for any Android phone:

   ```bash
   flutter build apk --release --dart-define-from-file=../../churches/<slug>/church.json
   ```

   `apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk` shows the
   church's name, not "Android Debug". Raise the build number in `pubspec.yaml` (`+2`, `+3`)
   for each update.

## Release a church's Android app

For a church that gives its app out by QR code instead of a store (ADR 0007; Google Play later).
Once per church:

1. In Cloudflare, create an R2 bucket and connect a subdomain of a domain you manage to it
   (R2 > bucket > Settings > Custom Domains), e.g. `get.example.org`.
2. Run `npx wrangler@4 login`.
3. Copy `churches/example/release.json` to `churches/<slug>/release.json` and fill it in. Set
   `UPDATE_URL` in `churches/<slug>/church.json` to `<baseUrl>/version.json`.

Each release: raise `version` in `pubspec.yaml` (the build number after `+` must go up), then
from the repo root run `apps/mobile/tool/release_android.sh <slug>` (add `--dry-run` to build and
check without uploading). It builds one APK for 32- and 64-bit phones, checks the church key,
version and contents, uploads `<apkName>-<version>-<build>.apk`, `version.json` and
`<apkName>.apk`, reads them back, and writes the QR code for `<baseUrl>/<apkName>.apk` to
`churches/<slug>/release/`. Phones already on the app see "A new version of the app is ready".

When the app reaches Google Play: in Play App Signing, upload this same key as the app signing
key (so Play updates the sideloaded copies in place), then set `storeUrl` in `release.json` and
release once more.

## Test it

- `flutter test`: unit, widget, accessibility and golden screenshot tests (CI runs the same).
- After a deliberate visual change: `flutter test --update-goldens test/goldens_test.dart`, then
  look at the images in `test/goldens/` before committing them.
- The speed check runs on an emulator or phone, from a first launch with no network:

  ```bash
  adb uninstall com.example.churchapp || true
  adb shell cmd connectivity airplane-mode enable
  flutter drive --profile --driver=test_driver/integration_test.dart \
    --target=integration_test/pew_flow_test.dart \
    --dart-define-from-file=../../churches/example/church.json
  adb shell cmd connectivity airplane-mode disable
  ```

  It times a number search, the hymn opening until its words show, and a word typed one
  letter at a time. It fails if results take 100 ms or more after the last key, or a hymn
  takes 300 ms or more to show its words. It prints the timings and, when the targets hold,
  saves them in `build/integration_response_data.json`. For the cold start, run
  `adb shell am force-stop com.example.churchapp` and then
  `adb shell am start -W -n com.example.churchapp/com.example.church_app.MainActivity`:
  `TotalTime` should stay under 2000 ms. The package ID is the church file's `APP_ID`; the
  activity keeps the app's own namespace.

## Fonts

Literata, Fraunces, Inter and Atkinson Hyperlegible (SIL Open Font License 1.1) are in
`assets/fonts` with their licences in `assets/fonts/licenses` (Settings, Licences shows them).
`tool/fetch_fonts.sh` downloads them again.

## Layout

```
lib/
  main.dart, startup.dart, app.dart
  core/       config, theme, database, platform, router, shared widgets, labels
  features/   home, search, hymnal, readings, settings, item_menu (domain / data / presentation)
```
