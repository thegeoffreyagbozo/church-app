import 'package:content_import/content_import.dart';
import 'package:test/test.dart';

ImportPlan plan(String text, {bool publishAll = false}) => planImport(
      parseSources([Source('t.txt', text)]),
      currentYear: 2026,
      publishAll: publishAll,
    );

Map<String, Object?> row(ImportPlan p, String table, String id) =>
    p.rows.singleWhere((r) => r.table == table && r.values['id'] == id).values;

Map<String, Object?> hymnNumbered(ImportPlan p, int number) => p.rows
    .singleWhere((r) => r.table == 'hymns' && r.values['number'] == number)
    .values;

/// Hymn 267 with its Words credit replaced.
String hymn267Words(String words) =>
    hymn267.replaceFirst('Words: Thomas Hastings, 1784-1872', 'Words: $words');

// Ids below were computed independently with Python's uuid.uuid5 and the importer's
// namespace, from keys like "hymn/en/Hymns/267".
const hymnsId = '91be5deb-0b63-57a8-ae89-73daa5a168d3';
const serviceMusicId = 'cc95e830-9d21-5471-b488-79ddc1d8f3d1';
const hymn267Id = 'adc30a52-ba79-5b60-aea7-82989017a58b';
const hymn267Verse1Id = '5009afcc-f354-52b5-b484-ddf178687192';
const doxologyId = '94a082b9-7e85-59a2-8433-a7adb90b6194';
const communionId = '9135a439-31ab-5dfa-9fa0-2dc8cf675fac';
const benedictionsId = '1418878a-1bef-52b8-aab8-71e5a51c4e8c';
const benedictionsPart2Id = 'aaa3f5d2-739c-5535-8549-e36e944bad93';
const covenantId = '70163509-9b99-5c9e-9c0d-d9655917c6bd';
const hisBirthId = 'd980a9eb-54f8-5732-8cb6-392b638a50c6';
const holySpiritId = 'b8cef61e-3b5d-5672-a058-bdff462c17e6';
const hymn85Id = 'afac7e8f-966a-5c92-9f75-a94d3319e4e1';
const hymn158Id = '2f1bed23-eef3-5b4b-93d9-4d069ac72ae6';
const hymn267Music1Id = '6c420fa3-9739-5523-8a77-6e771c0cd03e';
const hymn267Music2Id = '54aa6c6f-a3f1-56a9-95f2-79e347184cbd';

const hymn267 = '''
SECTION Hymns
HYMN 267
Title: All Things Work Out for Good
Tune: Ortonville
Words: Thomas Hastings, 1784-1872
Music: John W. Peterson, 1921-
Arranged: John W. Peterson, 1921-

1
All things work out for good, we know - such is God's great design;

2
This is the faith that keeps me still,
no matter what the test,
''';

const doxology = '''
SECTION Service Music
HYMN
Title: Doxology
Words: Thomas Ken, 1637-1711

Praise God, from whom all blessings flow;
''';

void main() {
  group('firstLineOf', () {
    test('stops at the end of the first printed line, without its punctuation',
        () {
      expect(
        firstLineOf('Praise God, from whom all blessings flow;\nPraise Him'),
        'Praise God, from whom all blessings flow',
      );
    });

    test('cuts a paragraph verse at the last punctuation within 60 characters',
        () {
      expect(
        firstLineOf(
          'How firm a foundation, ye saints of the Lord, is laid for your faith in His '
          'excellent Word!',
        ),
        'How firm a foundation, ye saints of the Lord',
      );
    });
  });

  group('hymns', () {
    test('a hymn row carries its printed details under a stable id', () {
      final h = row(plan(hymn267), 'hymns', hymn267Id);
      expect(h['hymnal_id'], hymnsId);
      expect(h['number'], 267);
      expect(h['title'], 'All Things Work Out for Good');
      expect(h['first_line'], 'All things work out for good');
      expect(h['author'], 'Thomas Hastings, 1784-1872');
      expect(
        h['composer'],
        'John W. Peterson, 1921-; arranged by John W. Peterson, 1921-',
      );
      expect(h['tune_name'], 'Ortonville');
    });

    test('its verses become sections with stable ids and positions', () {
      final p = plan(hymn267);
      final v1 = row(p, 'hymn_sections', hymn267Verse1Id);
      expect(v1['hymn_id'], hymn267Id);
      expect(v1['section_type'], 'verse');
      expect(v1['section_number'], 1);
      expect(v1['position'], 0);
      expect(
        v1['lyrics'],
        "All things work out for good, we know - such is God's great design;",
      );
      expect(p.rowsOf('hymn_sections'), hasLength(2));
    });

    test('a protected hymn is listed, but its words and music are not shown',
        () {
      final h = row(
        plan(hymn267Words('Fanny J. Crosby, 1920-1990')),
        'hymns',
        hymn267Id,
      );
      expect(h['published'], isTrue);
      expect(h['words_shown'], isFalse);
      expect(h['is_public_domain'], isFalse);
      expect(h['music_shown'], isFalse);
    });

    test('words credited without dates are not shown', () {
      final h = row(plan(hymn267Words('Source unknown')), 'hymns', hymn267Id);
      expect(h['published'], isTrue);
      expect(h['words_shown'], isFalse);
    });

    test('old words with a modern tune show the words but not the music', () {
      final h = row(plan(hymn267), 'hymns', hymn267Id);
      expect(h['published'], isTrue);
      expect(h['words_shown'], isTrue);
      expect(h['is_public_domain'], isTrue);
      expect(h['music_shown'], isFalse);
    });

    test('modern words with an old tune hide the words but show the music', () {
      const text = '''
SECTION Hymns
HYMN 9
Title: New Words
Words: A. Living Writer, 1950-
Music: Lowell Mason, 1792-1872

1
New words to an old tune.
''';
      final h = hymnNumbered(plan(text), 9);
      expect(h['words_shown'], isFalse);
      expect(h['music_shown'], isTrue);
    });

    test('with no words credit, the words are judged by all the credits', () {
      const oldTune = '''
SECTION Hymns
HYMN 42
Title: All Hail the Power
Music: Oliver Holden, 1765-1844

1
All hail the power of Jesus' name!
''';
      final h = hymnNumbered(plan(oldTune), 42);
      expect(h['words_shown'], isTrue);
      expect(h['music_shown'], isTrue);
      final modernTune = oldTune.replaceFirst(
        'Oliver Holden, 1765-1844',
        'John W. Peterson, 1921-',
      );
      final m = hymnNumbered(plan(modernTune), 42);
      expect(m['words_shown'], isFalse);
      expect(m['music_shown'], isFalse);
    });

    test('a public domain label frees words and music', () {
      final labelled = hymn267.replaceFirst(
        'Title: All Things Work Out for Good',
        'Title: All Things Work Out for Good\nCopyright: public domain',
      );
      final h = row(plan(labelled), 'hymns', hymn267Id);
      expect(h['words_shown'], isTrue);
      expect(h['music_shown'], isTrue);
    });

    test('publishAll shows protected words and music', () {
      final h = row(
        plan(hymn267Words('Fanny J. Crosby, 1920-1990'), publishAll: true),
        'hymns',
        hymn267Id,
      );
      expect(h['words_shown'], isTrue);
      expect(h['music_shown'], isTrue);
      expect(h['is_public_domain'], isFalse);
    });

    test('a public-domain hymn is published, but a draft never is', () {
      final d = row(plan(doxology), 'hymns', doxologyId);
      expect(d['number'], isNull);
      expect(d['is_public_domain'], isTrue);
      expect(d['published'], isTrue);
      expect(d['words_shown'], isTrue);
      expect(d['music_shown'], isTrue);
      final draft = doxology.replaceFirst('Words:', 'Status: draft\nWords:');
      expect(
        row(plan(draft, publishAll: true), 'hymns', doxologyId)['published'],
        isFalse,
      );
    });

    test('sections become hymnals in book order, with the main one as default',
        () {
      final p = plan('$doxology\n$hymn267');
      final serviceMusic = row(p, 'hymnals', serviceMusicId);
      expect(serviceMusic['name'], 'Service Music');
      expect(serviceMusic['sort_order'], 0);
      expect(serviceMusic['is_default'], isFalse);
      final hymns = row(p, 'hymnals', hymnsId);
      expect(hymns['sort_order'], 1);
      expect(hymns['is_default'], isTrue);
      expect(hymns['published'], isTrue);
    });

    test('a topic becomes a shared category that its hymns point to', () {
      final p = plan('''
SECTION Service Music
TOPIC Communion
HYMN
Title: Let Us Break Bread Together
Words: Traditional

1
Let us break bread together on our knees.
''');
      final c = row(p, 'hymn_categories', communionId);
      expect(c['key'], 'communion');
      expect(c['name'], 'Communion');
      expect(c['hymnal_id'], isNull);
      expect(p.rowsOf('hymns').single.values['category_id'], communionId);
    });

    test('a group becomes a category of its section, in book order', () {
      final p = plan('''
SECTION Hymns
GROUP Jesus Our Savior / His Birth
HYMN 85
Title: Joy to the World
Words: Isaac Watts, 1674-1748

1
Joy to the world! the Lord is come;

GROUP The Holy Spirit
HYMN 158
Title: Holy Ghost, with Light Divine
Words: Andrew Reed, 1787-1862

1
Holy Ghost, with light divine,
''');
      final birth = row(p, 'hymn_categories', hisBirthId);
      expect(birth['hymnal_id'], hymnsId);
      expect(birth['theme'], 'Jesus Our Savior');
      expect(birth['name'], 'His Birth');
      expect(birth['key'], 'jesus-our-savior-his-birth');
      expect(birth['sort_order'], 0);
      final spirit = row(p, 'hymn_categories', holySpiritId);
      expect(spirit['theme'], isNull);
      expect(spirit['sort_order'], 1);
      expect(row(p, 'hymns', hymn85Id)['category_id'], hisBirthId);
      expect(row(p, 'hymns', hymn158Id)['category_id'], holySpiritId);
    });
  });

  group('readings', () {
    test('a collection keeps each part\'s number, reader and reference', () {
      final p = plan('''
READING 60
Title: Benedictions
Kind: benedictions

1. The grace of the Lord Jesus Christ be with you all. Amen.
Ref: II Corinthians 13:14

2. Now unto the King eternal be honour and glory. Amen.
Ref: I Timothy 1:17
''');
      final r = row(p, 'readings', benedictionsId);
      expect(r['kind'], 'benediction');
      expect(r['number'], 60);
      expect(r['is_public_domain'], isTrue);
      expect(r['published'], isTrue);
      final part = row(p, 'reading_parts', benedictionsPart2Id);
      expect(part['reading_id'], benedictionsId);
      expect(part['position'], 1);
      expect(part['number'], 2);
      expect(part['speaker'], 'leader');
      expect(
        part['body'],
        'Now unto the King eternal be honour and glory. Amen.',
      );
      expect(part['scripture_ref'], 'I Timothy 1:17');
    });

    test('an unnumbered reading is keyed by its kind and title', () {
      final p = plan(
        'COVENANT\nTitle: The Church Covenant\n\nWe covenant together.\n',
      );
      expect(row(p, 'readings', covenantId)['number'], isNull);
    });
  });

  test('each hymn and reading soft-deletes the children it no longer has', () {
    final p = plan(
      '$hymn267\nCOVENANT\nTitle: The Church Covenant\n\nWe covenant together.\n',
    );
    expect(
      [
        for (final c in p.cleanups)
          '${c.table} ${c.parentColumn} ${c.parentId} ${c.keep}',
      ],
      [
        'hymn_sections hymn_id $hymn267Id 2',
        'reading_parts reading_id $covenantId 1',
      ],
    );
  });

  group('notation', () {
    Book book({String credits = 'Words: Isaac Watts, 1674-1748\n'}) =>
        parseSources(
          [
            Source(
              'b.txt',
              'SECTION Hymns\nHYMN 8\nTitle: All People\n$credits\n1\nAll people\n',
            ),
          ],
          defaultSection: 'Hymns',
        );

    test('a hymn with notation gets one musicxml asset row and an upload', () {
      final plan = planImport(
        book(),
        currentYear: 2026,
        notation: [const NotationEntry('Hymns', '8', '/n/008.mxl', 1)],
      );
      final hymnId = plan.rowsOf('hymns').single.values['id']! as String;
      final row = plan.rowsOf('hymn_assets').single.values;
      expect(row['kind'], 'musicxml');
      expect(row['storage_path'], '$hymnId/notation.mxl');
      expect(row['hymn_id'], hymnId);
      expect(plan.uploads.single.file, '/n/008.mxl');
      expect(plan.uploads.single.path, '$hymnId/notation.mxl');
    });

    // A notation file carries the verses as lyrics, so protected words keep it out of the
    // public bucket as surely as protected music does.
    for (final (what, credits) in [
      (
        'its words are protected',
        'Words: A. Living Writer, 1950-\nMusic: Lowell Mason, 1792-1872\n',
      ),
      (
        'music',
        'Words: Isaac Watts, 1674-1748\nMusic: John W. Peterson, 1921-\n'
      ),
    ]) {
      test('notation is not uploaded when $what', () {
        final plan = planImport(
          book(credits: credits),
          currentYear: 2026,
          notation: [const NotationEntry('Hymns', '8', '/n/008.mxl', 1)],
        );
        expect(plan.rowsOf('hymn_assets'), hasLength(1));
        expect(plan.uploads, isEmpty);
      });
    }

    test('re-importing cleans up only notation rows', () {
      final plan = planImport(book(), currentYear: 2026, notation: const []);
      final cleanup =
          plan.cleanups.singleWhere((c) => c.table == 'hymn_assets');
      expect(cleanup.kind, 'musicxml');
      expect(cleanup.keep, 0);
    });

    test('without a notation map nothing about notation is written', () {
      final plan = planImport(book(), currentYear: 2026);
      expect(plan.rowsOf('hymn_assets'), isEmpty);
      expect(plan.cleanups.where((c) => c.table == 'hymn_assets'), isEmpty);
      expect(plan.uploads, isEmpty);
    });
  });
}
