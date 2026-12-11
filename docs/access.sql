-- My DayTender: requests and approval
-- Run once in Supabase > SQL Editor > New query. Safe to run again.

-- 1. A list of people who asked to join, and whether they're approved.
create table if not exists public.access (
  email       text primary key,
  status      text not null default 'pending' check (status in ('pending','approved','declined')),
  note        text,
  created_at  timestamptz not null default now(),
  decided_at  timestamptz
);
alter table public.access enable row level security;

-- Anyone (signed in or not) can ask to join, but only as "pending".
drop policy if exists "anyone can request" on public.access;
create policy "anyone can request" on public.access
  for insert to anon, authenticated
  with check (status = 'pending' and email = lower(email));

-- People can see their own request. The owner can see everyone's.
drop policy if exists "see own or owner sees all" on public.access;
create policy "see own or owner sees all" on public.access
  for select to authenticated
  using (email = lower(auth.jwt()->>'email') or lower(auth.jwt()->>'email') = 'woohaa98@gmail.com');

-- Only the owner can approve, decline or add people.
drop policy if exists "owner decides" on public.access;
create policy "owner decides" on public.access
  for update to authenticated
  using (lower(auth.jwt()->>'email') = 'woohaa98@gmail.com')
  with check (lower(auth.jwt()->>'email') = 'woohaa98@gmail.com');
drop policy if exists "owner adds" on public.access;
create policy "owner adds" on public.access
  for insert to authenticated
  with check (lower(auth.jwt()->>'email') = 'woohaa98@gmail.com');

grant insert on public.access to anon;
grant select, insert, update on public.access to authenticated;

-- 2. Everyone who already has an account is approved, you included.
insert into public.access (email, status, decided_at)
  select lower(email), 'approved', now() from auth.users where email is not null
  on conflict (email) do update set status = 'approved';
insert into public.access (email, status, decided_at)
  values ('woohaa98@gmail.com', 'approved', now())
  on conflict (email) do update set status = 'approved';

-- 3. Planner data only opens for approved people.
drop policy if exists "approved only" on public.docs;
create policy "approved only" on public.docs as restrictive
  for all to authenticated
  using (exists (select 1 from public.access a where a.email = lower(auth.jwt()->>'email') and a.status = 'approved'))
  with check (exists (select 1 from public.access a where a.email = lower(auth.jwt()->>'email') and a.status = 'approved'));

notify pgrst, 'reload schema';
