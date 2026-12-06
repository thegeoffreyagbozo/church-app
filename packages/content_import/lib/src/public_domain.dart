/// "1784-1872", "c. 1510-c. 1561", "760-821", or an open "1921-" (the person was alive
/// when printed).
final _lifeSpan = RegExp(r'\b(\d{2,4})\s*-\s*(?:c\.\s*)?(\d{2,4})?');
final _year = RegExp(r'\b(\d{4})\b');

/// "12th century", "late 16th century", "c. 8th C".
final _century = RegExp(
  r'\b(\d{1,2})(?:st|nd|rd|th)\s+c(?:entury)?\b',
  caseSensitive: false,
);

/// "(verses 2-5)", "st. 1-3": verse numbers, not dates.
final _verses = RegExp(
  r'\b(?:verses?|stanzas?|st\.|vv?\.)\s*[\d,\s-]+',
  caseSensitive: false,
);

/// The latest century whose writers have surely been dead for 70 years.
const _latestFreeCentury = 18;
final _traditional =
    RegExp(r'\b(traditional|anonymous)\b', caseSensitive: false);

/// Whether a hymn with these printed [credits] is in the public domain in [currentYear].
///
/// Ghana protects works for the author's life plus 70 years, so a work is free from the
/// 1st of January after 70 full years have passed since the latest death among its
/// credits. Credits without dates cannot be confirmed, so they count as protected, except
/// a source of the 18th century or earlier. A [copyright] label, when given, decides on
/// its own.
bool isPublicDomain(
  List<String> credits, {
  required int currentYear,
  String? copyright,
}) {
  if (copyright != null) {
    return copyright.trim().toLowerCase() == 'public domain';
  }
  if (credits.isEmpty) return false;
  final latestFreeDeathYear = currentYear - 71;
  return credits.every((c) => _isFree(c, latestFreeDeathYear));
}

bool _isFree(String printed, int latestFreeDeathYear) {
  final credit = printed.replaceAll(_verses, ' ');
  if (_traditional.hasMatch(credit)) return true;
  final spans = _lifeSpan.allMatches(credit).toList();
  if (spans.isNotEmpty) {
    return spans.every(
      (s) =>
          s.group(2) != null && int.parse(s.group(2)!) <= latestFreeDeathYear,
    );
  }
  // No life span: a source counts from its publication year, or from its century when
  // that is the 18th or earlier. A 19th-century writer may have lived past the cutoff.
  final years = _year.allMatches(credit).map((m) => int.parse(m.group(1)!));
  final centuries =
      _century.allMatches(credit).map((m) => int.parse(m.group(1)!));
  if (years.isEmpty && centuries.isEmpty) return false;
  return years.every((y) => y <= latestFreeDeathYear) &&
      centuries.every((c) => c <= _latestFreeCentury);
}
