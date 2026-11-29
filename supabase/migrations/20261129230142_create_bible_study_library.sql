create table if not exists public.bible_studies (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(btrim(title)) between 3 and 180),
  summary text not null default '',
  scripture_reference text not null default '',
  historical_context text not null default '',
  verse_explanation text not null default '',
  cross_references text[] not null default '{}',
  practical_application text not null default '',
  reflection_questions text[] not null default '{}',
  author_name text not null default 'NGN Bible Study Team',
  status text not null default 'draft' check (status in ('draft','review','published','scheduled')),
  publish_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists bible_studies_publication_idx
  on public.bible_studies (publish_at desc, created_at desc)
  where status in ('published','scheduled');

alter table public.bible_studies enable row level security;
drop policy if exists "admins manage bible studies" on public.bible_studies;
create policy "admins manage bible studies" on public.bible_studies
  for all to authenticated using (is_admin()) with check (is_admin());
drop policy if exists "public read published bible studies" on public.bible_studies;
create policy "public read published bible studies" on public.bible_studies
  for select to anon, authenticated using (
    status in ('published','scheduled') and publish_at is not null and publish_at <= now()
  );
grant select on public.bible_studies to anon, authenticated;
grant insert, update, delete on public.bible_studies to authenticated;
