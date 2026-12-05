# ADR 0013: Drawn notation only

**Status:** Accepted · **Date:** 2026-12-05 · **Supersedes:** [ADR 0011](0011-sheet-music-images.md)

## Context
ADR 0011 bundled each hymn's music as pictures cut from the choir book's scan. The book is a
1968 publication: its engraved pages are the publisher's work even where a hymn is public
domain, and the app is about to go to the whole congregation.

## Decision
- **No scanned pages in the app.** The Music view shows drawn notation (ADR 0012) when a hymn has
  a notation file; otherwise its details card, "Music for this hymn is coming." and the words.
- The content build bundles only `musicxml` assets (schema 6 drops `hymn_music`); image assets in
  Supabase are ignored, not deleted. The importer no longer takes `--music`.
- Notation is added hymn by hymn in later app updates; at launch only the Doxology has it.

## Consequences
- The choir has music for few hymns until more are transcribed into MusicXML.
- The APK no longer carries hundreds of pictures.
- The full-screen zoom viewer is gone; drawn notation re-flows to the screen instead.
