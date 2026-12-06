-- Protected hymns are listed by number, title and first line; their words and drawn music
-- stay in the database (see packages/content_import/README.md).
alter table public.hymns
  add column words_shown boolean not null default true,
  add column music_shown boolean not null default true;

drop policy hymn_sections_read on public.hymn_sections;
create policy hymn_sections_read on public.hymn_sections
  for select to anon, authenticated using (
    deleted_at is null and exists (
      select 1 from public.hymns h
      where h.id = hymn_id and h.published and h.words_shown and h.deleted_at is null));

-- Notation carries the verses as lyrics, so it needs the words to be shown as well.
drop policy hymn_assets_read on public.hymn_assets;
create policy hymn_assets_read on public.hymn_assets
  for select to anon, authenticated using (
    deleted_at is null and exists (
      select 1 from public.hymns h
      where h.id = hymn_id and h.published and h.words_shown and h.music_shown
        and h.deleted_at is null));
