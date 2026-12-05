import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:shared/shared.dart';

import 'database.dart';
import 'music_files.dart';
import 'search_index.dart';
import 'snapshot.dart';

/// When a bundled hymn book was built, read from the small `content.json` written next
/// to it, so the app can spot a newer bundle without opening the database.
class BundleVersion {
  const BundleVersion(this.builtAt, this.schemaVersion);

  factory BundleVersion.parse(String source) {
    final json = jsonDecode(source) as Map<String, Object?>;
    return BundleVersion(
      DateTime.parse(json['builtAt']! as String),
      json['schemaVersion']! as int,
    );
  }

  final DateTime builtAt;
  final int schemaVersion;

  Map<String, Object?> toJson() => {
    'builtAt': builtAt.toUtc().toIso8601String(),
    'schemaVersion': schemaVersion,
  };
}

/// The `content.json` that goes next to [databasePath].
String versionFileFor(String databasePath) =>
    p.join(p.dirname(databasePath), 'content.json');

/// Writes a complete hymn book to [outPath]: the content of [snapshot] with the
/// notation read from [musicFiles], its search index and the bundle info, plus the
/// `content.json` beside it.
Future<ImportSummary> buildContentDatabase(
  ContentSnapshot snapshot, {
  required String outPath,
  required DateTime builtAt,
  required String source,
  MusicFiles? musicFiles,
}) async {
  final out = File(outPath);
  await out.parent.create(recursive: true);
  for (final old in [out, File('$outPath-journal')]) {
    if (old.existsSync()) old.deleteSync();
  }
  final notation = await readNotationFiles(snapshot, musicFiles);
  final db = ContentDatabase(NativeDatabase(out));
  try {
    final summary = await importSnapshot(db, snapshot, notation: notation);
    await rebuildSearchIndex(db);
    await db
        .into(db.bundleInfo)
        .insert(
          BundleInfoCompanion.insert(
            id: const Value(1),
            builtAt: builtAt.toUtc(),
            source: source,
            schemaVersion: ContentDatabase.version,
          ),
        );
    await db.customStatement('VACUUM');
    await File(versionFileFor(outPath)).writeAsString(
      jsonEncode(BundleVersion(builtAt, ContentDatabase.version).toJson()),
    );
    return summary;
  } finally {
    await db.close();
  }
}

/// Reads the notation of the hymns [snapshot] bundles from [files], by hymn id. A file
/// that isn't MusicXML stops the build. Without [files] there is none.
Future<Map<String, BundledNotation>> readNotationFiles(
  ContentSnapshot snapshot,
  MusicFiles? files,
) async {
  final notation = <String, BundledNotation>{};
  if (files == null) return notation;
  for (final r in bundledNotation(snapshot)) {
    final path = r['storage_path']! as String;
    final bytes = await files.read(
      r['storage_bucket'] as String? ?? 'sheet-music',
      path,
    );
    try {
      final facts = readNotationFacts(musicXmlFromFile(bytes));
      notation[r['hymn_id']! as String] = BundledNotation(
        bytes,
        facts.verses.length,
      );
    } on NotationFileException catch (e) {
      throw MusicFileException(path, 'not a MusicXML file: ${e.message}');
    }
  }
  return notation;
}
