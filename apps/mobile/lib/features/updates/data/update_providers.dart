import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/church_config.dart';
import '../../../core/database/content_providers.dart';
import '../../../core/platform/platform_services.dart';
import '../domain/app_release.dart';
import '../domain/update_notice.dart';
import 'release_source.dart';

final releaseSourceProvider = Provider<ReleaseSource>(
  (ref) => const HttpReleaseSource(),
);

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// How long after the first frame the first check waits, so startup isn't slowed.
final updateCheckDelayProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 3),
);

final updateNoticeProvider =
    NotifierProvider<UpdateNoticeController, UpdateNotice?>(
      UpdateNoticeController.new,
    );

/// Checks the church's download site for a newer build (Android copies not from
/// Google Play) and keeps what Home should say about it.
class UpdateNoticeController extends Notifier<UpdateNotice?> {
  static const interval = Duration(hours: 24);
  static const _checkedAt = 'update.checkedAt';
  static const _release = 'update.release';
  static const _dismissedBuild = 'update.dismissedBuild';
  static const _dismissedStore = 'update.dismissedStore';

  var _checking = false;

  @override
  UpdateNotice? build() => null;

  /// Reads `version.json` at most once every [interval] after a good read, and
  /// otherwise uses the last one read. Never throws.
  Future<void> check() async {
    final url = ref.read(churchConfigProvider).updateUrl;
    if (url == null || _checking) return;
    _checking = true;
    try {
      final install = await ref.read(installInfoProvider.future);
      if (!install.android || install.fromPlay) return;
      final user = ref.read(userDataProvider);
      final saved = await user.settings();
      final now = ref.read(clockProvider)().toUtc();
      final checkedAt = DateTime.tryParse(saved[_checkedAt] ?? '');
      final fresh =
          checkedAt != null &&
          !now.isBefore(checkedAt) &&
          now.difference(checkedAt) < interval;
      AppRelease? release;
      if (fresh) {
        release = AppRelease.parse(saved[_release] ?? '');
      } else {
        release = await ref.read(releaseSourceProvider).fetch(url);
        if (release != null) {
          await user.saveSetting(_checkedAt, now.toIso8601String());
          await user.saveSetting(_release, release.toJsonString());
        }
      }
      if (release == null) return;
      state = noticeFor(
        release,
        installedBuild: install.build,
        dismissed: Dismissed(
          build: int.tryParse(saved[_dismissedBuild] ?? ''),
          storeUrl: saved[_dismissedStore],
        ),
      );
    } on Exception catch (e) {
      debugPrint('Update check failed: $e');
    } finally {
      _checking = false;
    }
  }

  /// "Not now": hides this notice until a higher build or another store link.
  Future<void> dismiss() async {
    final notice = state;
    state = null;
    final user = ref.read(userDataProvider);
    switch (notice) {
      case NewVersionNotice(:final release):
        await user.saveSetting(_dismissedBuild, '${release.build}');
      case OnStoreNotice(:final storeUrl):
        await user.saveSetting(_dismissedStore, '$storeUrl');
      case null:
        break;
    }
  }
}
