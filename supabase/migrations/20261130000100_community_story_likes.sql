-- One heart reaction per signed-in member per active community status.
create table if not exists public.community_story_likes (
  id uuid primary key default gen_random_uuid(),
  story_id uuid not null references public.community_stories(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint community_story_likes_one_per_member unique (story_id, user_id)
);

create index if not exists community_story_likes_story_idx
  on public.community_story_likes (story_id);

alter table public.community_story_likes enable row level security;
revoke all on table public.community_story_likes from anon, authenticated;
grant select, insert, delete on table public.community_story_likes to authenticated;

create policy community_story_likes_read_active_status
  on public.community_story_likes
  for select to authenticated
  using (
    exists (
      select 1 from public.community_stories s
      where s.id = community_story_likes.story_id
        and (s.expires_at > now() or s.author_id = (select auth.uid()))
    )
  );

create policy community_story_likes_insert_member
  on public.community_story_likes
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false
    and exists (
      select 1
      from public.community_stories s
      join public.profiles p on p.id = (select auth.uid())
      where s.id = community_story_likes.story_id
        and s.expires_at > now()
        and s.author_id <> (select auth.uid())
        and p.is_muted = false
        and p.is_banned = false
    )
  );

create policy community_story_likes_delete_own_or_admin
  on public.community_story_likes
  for delete to authenticated
  using (user_id = (select auth.uid()) or (select public.is_admin()));
