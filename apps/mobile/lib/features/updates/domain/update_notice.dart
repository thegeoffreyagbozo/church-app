import 'app_release.dart';

/// What Home tells a member about a newer app.
sealed class UpdateNotice {
  const UpdateNotice();
}

/// A newer build can be downloaded from the church's site.
final class NewVersionNotice extends UpdateNotice {
  const NewVersionNotice(this.release);
  final AppRelease release;
}

/// The app is on Google Play; this copy came from the download site.
final class OnStoreNotice extends UpdateNotice {
  const OnStoreNotice(this.storeUrl);
  final Uri storeUrl;
}

/// What "Not now" was last tapped on.
class Dismissed {
  const Dismissed({this.build, this.storeUrl});
  final int? build;
  final String? storeUrl;
}

/// The notice for [release] on a phone running [installedBuild], or null for none.
UpdateNotice? noticeFor(
  AppRelease release, {
  required int installedBuild,
  Dismissed dismissed = const Dismissed(),
}) {
  final store = release.storeUrl;
  if (store != null) {
    return dismissed.storeUrl == '$store' ? null : OnStoreNotice(store);
  }
  if (release.build <= installedBuild) return null;
  if ((dismissed.build ?? 0) >= release.build) return null;
  return NewVersionNotice(release);
}
