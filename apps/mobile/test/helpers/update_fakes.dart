import 'package:church_app/core/config/church_config.dart';
import 'package:church_app/core/platform/platform_services.dart';
import 'package:church_app/features/updates/data/release_source.dart';
import 'package:church_app/features/updates/data/update_providers.dart';
import 'package:church_app/features/updates/domain/app_release.dart';
import 'package:flutter_riverpod/misc.dart';

/// Always answers with [release].
class FixedReleaseSource implements ReleaseSource {
  FixedReleaseSource(this.release);
  final AppRelease release;

  @override
  Future<AppRelease?> fetch(Uri url) async => release;
}

/// A sideloaded Android copy at build 2, with UPDATE_URL set, whose site offers
/// [release]; the first check runs at once.
List<Override> updates(AppRelease release) => [
  churchConfigProvider.overrideWithValue(
    ChurchConfig(updateUrl: Uri.parse('https://get.example.org/version.json')),
  ),
  installInfoProvider.overrideWith(
    (ref) async => const InstallInfo(build: 2, fromPlay: false, android: true),
  ),
  releaseSourceProvider.overrideWithValue(FixedReleaseSource(release)),
  updateCheckDelayProvider.overrideWithValue(Duration.zero),
];
