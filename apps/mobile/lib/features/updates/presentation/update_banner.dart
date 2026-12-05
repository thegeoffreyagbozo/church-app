import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/platform_services.dart';
import '../../../core/theme/hymnal_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/update_providers.dart';
import '../domain/update_notice.dart';

/// Home's notice of a newer build, or that the app is on Google Play.
class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notice = ref.watch(updateNoticeProvider);
    if (notice == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = HymnalTheme.of(context);
    final (message, action, link) = switch (notice) {
      NewVersionNotice(:final release) => (
        l10n.updateReady,
        l10n.updateDownload,
        release.apkUrl,
      ),
      OnStoreNotice(:final storeUrl) => (
        l10n.updateOnPlay,
        l10n.updateGetOnPlay,
        storeUrl,
      ),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.palette.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(message, style: theme.text.bodyStrong),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: () => ref.read(launcherProvider).open(link),
                child: Text(action),
              ),
              TextButton(
                onPressed: () =>
                    ref.read(updateNoticeProvider.notifier).dismiss(),
                child: Text(l10n.notNow),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
