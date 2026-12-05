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
