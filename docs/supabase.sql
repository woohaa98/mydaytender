-- Daytender: one private table that holds each person's planner pages.
-- Run once in Supabase: SQL Editor -> New query -> paste -> Run.

create table if not exists public.docs (
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  path       text not null,
  data       jsonb not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, path)
);

-- Row Level Security: each signed-in person can only see and change their own rows.
alter table public.docs enable row level security;

create policy "Read own pages"   on public.docs for select to authenticated using (auth.uid() = user_id);
create policy "Add own pages"    on public.docs for insert to authenticated with check (auth.uid() = user_id);
create policy "Change own pages" on public.docs for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "Delete own pages" on public.docs for delete to authenticated using (auth.uid() = user_id);
