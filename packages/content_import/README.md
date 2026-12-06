# content_import

Turns a hymn book transcribed into plain text (hymns, responsive readings, creeds, the church
covenant) into one SQL script that loads it into a church's Supabase project (ADR 0008).

## Run it

```bash
cd packages/content_import
dart run content_import ~/Documents/<church>/transcribed/*.txt --out ~/Documents/<church>/import.sql

# then, from the repo root, linked to that church's project:
supabase db query --linked -f ~/Documents/<church>/import.sql
```

- Import **every** batch file in one run, in book order: unnumbered pieces are ordered by where
  they appear.
- Nothing is written if any file has an error; each error names the file and line to fix.
- Running it again after a correction updates the same rows, because ids come from the section
  and number (or the kind and title). Renaming an unnumbered piece creates a new row instead.
- Every hymn but a `Status: draft` one is listed. Its words are shown only when the words
  and translator credits are public domain (life + 70 years, as in Ghana; a source of the
  18th century or earlier counts as free) or a `Copyright: public domain` label says so;
  otherwise the app lists its number, title and first line and sends members to the
  printed book. Drawn music follows the music and
  arranger credits the same way. A hymn with no words credit is judged by all its credits.
  The summary lists the hymns shown without words. Readings are published unless a
  `Copyright` label protects them. `--publish-all` overrides all this for development
  only. Drafts are never published.
- Real church content and the generated SQL stay outside this public repo (ADR 0007).

## Notation

`--notation <notation.tsv>` loads drawn music (ADR 0012): `section<TAB>number or title<TAB>file`,
the file a compressed MusicXML (`.mxl`) beside the map. Each hymn gets one `hymn_assets` row of
kind `musicxml` at `<hymn id>/notation.mxl` in the `sheet-music` bucket; re-importing replaces only
notation rows. The import prints the `supabase storage cp` command for each file: run them
before building the hymn book. Scanned pages are not loaded any more (ADR 0013);
`test/fixtures/sample_notation.tsv` is an example.

A notation file must be laid out so the app can tell the parts apart, or the import stops:

- two staves; on the top staff soprano is the first voice and alto the second, on the bottom
  staff tenor then bass (MuseScore numbers them 1, 2 and 5, 6);
- the words on the soprano, one lyric number per verse, from 1 without gaps (a refrain written
  once as verse 1 is sung after every verse);
- no title or credits (the app shows them).

Words that differ from the batch text are warnings, ignoring case, punctuation and hyphens.

## Format

`test/fixtures/sample_book.txt` is a complete example. Lines starting with `#` are notes.

| Line | Meaning |
|---|---|
| `SECTION <name>` | Starts a numbering series (Hymns, Supplementary Hymns, Service Music). |
| `TOPIC <name>` | Topic of the hymns that follow, until the next `TOPIC` or `SECTION`. |
| `GROUP <part> / <subheading>` | The book's contents heading of the hymns that follow, in the current section, until the next `GROUP`, `TOPIC` or `SECTION`. A part without subheadings is just `GROUP <part>`. The app shows these as headings in the section list. |
| `HYMN <number>` | A hymn; leave the number off for unnumbered pieces. |
| `READING <number>` | A responsive reading. |
| `CREED`, `COVENANT` | Unnumbered readings. |
| `Label: value` | Right after the item line: `Title` (required), `Tune`, `Words`, `Music`, `Arranged`, `Translated`, `Scripture`, `Also sung to`, `Meter`, `Key`, `Copyright`, `Status: draft`; readings also take `Kind` (calls to worship, benedictions) and `Read by` (Leader, People, All). |
| a lone number | Starts that verse. `CHORUS` or `REFRAIN` starts the chorus. |
| `Leader:` `People:` `All:` | Who reads a line of a reading. |
| `1.` | Numbers an item in a collection, such as one benediction. |
| `Ref: ...` | Scripture reference of the line or item above. |
| `- ...` | A bullet inside the item above. `**bold**` is kept for emphasis. |
