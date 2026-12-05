import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../../core/database/content_providers.dart';
import '../../../core/platform/platform_services.dart';
import '../../../core/theme/hymnal_theme.dart';
import '../../../core/widgets/page_width.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../../l10n/app_localizations.dart';

/// What the hymns are for and how their copyright is respected, with the church's
/// email for rights holders. Act 690 has no worship exception, so this is a notice of
/// good faith, not a licence: the publish rule still decides which hymns appear.
class AboutHymnsScreen extends ConsumerWidget {
  const AboutHymnsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = HymnalTheme.of(context);
    final church = ref.watch(churchProvider).value;
    final email = church?.email;
    final side = sidePadding(context);
    Widget paragraph(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(text, style: theme.text.body),
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(0, 8, 0, listBottomPadding(context)),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: RoundIconButton(
                  icon: LucideIcons.chevronLeft,
                  label: l10n.back,
                  onPressed: () => context.pop(),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(side, 12, side, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(l10n.aboutHymns, style: theme.text.screenTitle),
                  ),
                  const SizedBox(height: 16),
                  paragraph(
                    l10n.aboutHymnsPurpose(church?.name ?? l10n.ourChurch),
                  ),
                  paragraph(l10n.aboutHymnsCredits),
                  paragraph(l10n.aboutHymnsUse),
                  if (email != null) ...[
                    paragraph(l10n.aboutHymnsContact),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(LucideIcons.mail),
                      title: Text(email, style: theme.text.bodyStrong),
                      onTap: () => ref
                          .read(launcherProvider)
                          .open(Uri(scheme: 'mailto', path: email)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
