import 'package:content_import/content_import.dart';
import 'package:test/test.dart';

void main() {
  bool pd(List<String> credits, {String? copyright}) =>
      isPublicDomain(credits, currentYear: 2026, copyright: copyright);

  test('everyone credited died over 70 years ago: public domain', () {
    expect(
      pd([
        'Thomas Ken, 1637-1711',
        'Louis Bourgeois, c. 1510-c. 1561, in the Genevan Psalter, 1551',
      ]),
      isTrue,
    );
  });

  test('an open-ended date (still living when printed) keeps it protected', () {
    expect(
      pd(['Thomas Hastings, 1784-1872', 'John W. Peterson, 1921-']),
      isFalse,
    );
  });

  test('protection lasts 70 full years after the year of death', () {
    expect(pd(['A Writer, 1880-1955']), isTrue);
    expect(pd(['A Writer, 1880-1956']), isFalse);
  });

  test('traditional texts are public domain', () {
    expect(pd(['Traditional']), isTrue);
  });

  test('credits without dates cannot be confirmed', () {
    expect(pd(['Edmond L. Budry', 'George Frederick Handel']), isFalse);
  });

  test('an anonymous source counts from its publication year', () {
    expect(pd(["From Caldwell's Union Harmony, 1837"]), isTrue);
  });

  test('no credits at all cannot be confirmed', () {
    expect(pd([]), isFalse);
  });

  test('a Copyright label overrides the printed dates', () {
    expect(pd([], copyright: 'public domain'), isTrue);
    expect(
      pd(['Thomas Ken, 1637-1711'], copyright: '1968 Stainer & Bell'),
      isFalse,
    );
  });

  test('ancient life spans with fewer than four digits count', () {
    expect(pd(['Theodulf of Orleans, 760-821']), isTrue);
    expect(pd(['Clement of Alexandria, c. 170-c. 220']), isTrue);
  });

  test('a century up to the 18th is public domain', () {
    expect(pd(['Latin hymn, 12th century']), isTrue);
    expect(pd(['John of Damascus, early 8th century']), isTrue);
    expect(pd(['Irish Hymn, c. 8th C']), isTrue);
    expect(pd(['French carol, 18th century?']), isTrue);
    expect(
      pd(['Attr. to William Kethe, late 16th century, alt. (from Psalm 100)']),
      isTrue,
    );
  });

  test('a 19th or 20th century credit cannot be confirmed', () {
    expect(pd(['S. J. Henderson, 19th century']), isFalse);
    expect(pd(['Paul White, 20th century']), isFalse);
  });

  test('a recent year beside an old century keeps it protected', () {
    expect(pd(['Latin hymn, 9th century; alt. 1982']), isFalse);
  });

  test('verse numbers are not mistaken for a life span', () {
    expect(pd(['A. Living Writer (verses 2-5)']), isFalse);
    expect(
      pd([
        'W. G. Ovens, 1870-1945 (verse 1); Gladys Westcott Roberts, 1888- '
            '(verses 2-5)',
      ]),
      isFalse,
    );
  });
}
