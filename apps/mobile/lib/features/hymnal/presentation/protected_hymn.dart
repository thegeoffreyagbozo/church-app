import 'package:content_db/content_db.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/labels.dart' show hymnName;
import '../../../core/router/app_router.dart';
import '../../../core/theme/hymnal_theme.dart';
import '../../../l10n/app_localizations.dart';

/// 'Hymn 41, "Title"', or '"Title"' when the hymn has no section or number.
String protectedHymnName(
  AppLocalizations l10n,
  Section? section,
  int? number,
  String title,
) {
  final name = section == null ? null : hymnName(l10n, section, number);
  return name == null ? '"$title"' : '$name, "$title"';
}

/// Opens hymn [id], or, when its words are under copyright, says to sing it from the
/// printed book. Nothing is added to Recently opened then.
void openHymn(
  BuildContext context, {
  required String id,
  required bool wordsShown,
  required String name,
}) {
  if (wordsShown) {
    context.push(hymnPath(id));
  } else {
    showProtectedHymnDialog(context, name);
  }
}

/// Tells the member that hymn [name] is under copyright and to sing it from the book.
Future<void> showProtectedHymnDialog(BuildContext context, String name) {
  final l10n = AppLocalizations.of(context);
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.protectedHymnTitle),
      content: Text(l10n.protectedHymnBody(name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    ),
  );
}

/// A protected hymn's list subtitle: its first line, then "IN YOUR HYMN BOOK".
class ProtectedSubtitle extends StatelessWidget {
  const ProtectedSubtitle({super.key, this.firstLine});

  final String? firstLine;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = HymnalTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (firstLine != null)
          Text(firstLine!, maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 4),
        // Upright, like every other label, though the first line above is italic.
        Text(
          l10n.inYourHymnBook.toUpperCase(),
          style: theme.text.listLabel.copyWith(fontStyle: FontStyle.normal),
        ),
      ],
    );
  }
}
