import 'dart:convert';
import 'dart:io';

import 'package:content_db/content_db.dart';
import 'package:drift/native.dart';

/// The public-domain sample content used across the tests.
ContentSnapshot loadSample() => ContentSnapshot.parse(
  File('test/fixtures/sample_content.json').readAsStringSync(),
);

/// An in-memory database holding the sample, with its search index built.
Future<ContentDatabase> sampleDatabase() async {
  final db = ContentDatabase(NativeDatabase.memory());
  await importSnapshot(db, loadSample());
  await rebuildSearchIndex(db);
  return db;
}

/// The sample with a notation file listed for [hymnId] at `<hymnId>/notation.mxl`.
ContentSnapshot sampleWithNotation(String hymnId) {
  final json =
      jsonDecode(File('test/fixtures/sample_content.json').readAsStringSync())
          as Map<String, Object?>;
  (json['hymn_assets']! as List<Object?>).add({
    'id': 'notation-$hymnId',
    'hymn_id': hymnId,
    'kind': 'musicxml',
    'storage_bucket': 'sheet-music',
    'storage_path': '$hymnId/notation.mxl',
    'sort_order': 0,
  });
  return ContentSnapshot.parse(jsonEncode(json));
}

/// The sample plus hymn 99, listed without its words (still under copyright). With
/// [leakedVerse] or [leakedNotation], the snapshot wrongly carries a verse or notation
/// for it.
ContentSnapshot sampleWithProtectedHymn({
  bool leakedVerse = false,
  bool leakedNotation = false,
}) {
  final json =
      jsonDecode(File('test/fixtures/sample_content.json').readAsStringSync())
          as Map<String, Object?>;
  (json['hymns']! as List<Object?>).add({
    'id': 'hymn-99',
    'hymnal_id': 'section-hymns',
    'category_id': null,
    'number': 99,
    'title': 'A Protected Hymn',
    'first_line': 'These words are still under copyright',
    'author': 'A. Living Writer, 1950-',
    'composer': null,
    'tune_name': null,
    'meter': null,
    'music_key': null,
    'scripture_ref': null,
    'chorister_notes': null,
    'is_public_domain': false,
    'words_shown': false,
    'music_shown': false,
    'sort_order': 99,
  });
  if (leakedVerse) {
    (json['hymn_sections']! as List<Object?>).add({
      'id': 'hymn-99-v1',
      'hymn_id': 'hymn-99',
      'section_type': 'verse',
      'section_number': 1,
      'position': 0,
      'lyrics': 'Unshareable words',
    });
  }
  if (leakedNotation) {
    (json['hymn_assets']! as List<Object?>).add({
      'id': 'notation-hymn-99',
      'hymn_id': 'hymn-99',
      'kind': 'musicxml',
      'storage_bucket': 'sheet-music',
      'storage_path': 'hymn-99/notation.mxl',
      'sort_order': 0,
    });
  }
  return ContentSnapshot.parse(jsonEncode(json));
}
