-- My DayTender: ready for public sign-up and the App Store
-- Run once in Supabase > SQL Editor > New query. Safe to run again.
-- Needs access.sql, shared.sql and supabase.sql to have been run first.

-- 1. One switch for open sign-up. Off until you turn it on in Settings.
create table if not exists public.app_config (
  key   text primary key,
  value jsonb not null
);
alter table public.app_config enable row level security;
insert into public.app_config (key, value) values ('open_signup', 'false'::jsonb)
  on conflict (key) do nothing;

drop policy if exists "anyone reads config" on public.app_config;
create policy "anyone reads config" on public.app_config
  for select to anon, authenticated using (true);

drop policy if exists "owner changes config" on public.app_config;
create policy "owner changes config" on public.app_config
  for update to authenticated
  using (lower(auth.jwt()->>'email') = 'woohaa98@gmail.com')
  with check (lower(auth.jwt()->>'email') = 'woohaa98@gmail.com');

grant select on public.app_config to anon, authenticated;
grant update on public.app_config to authenticated;

create or replace function public.signup_open() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select value = 'true'::jsonb from public.app_config where key = 'open_signup'), false);
$$;
grant execute on function public.signup_open() to anon, authenticated;

-- 2. When sign-up is open, anyone signed in can use the app
--    (unless you declined them). Approved people always can.
create or replace function public.may_use() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.access a
                 where a.email = lower(auth.jwt()->>'email') and a.status = 'approved')
      or (public.signup_open() and not exists (select 1 from public.access a
                 where a.email = lower(auth.jwt()->>'email') and a.status = 'declined'));
$$;
grant execute on function public.may_use() to authenticated;

drop policy if exists "approved only" on public.docs;
create policy "approved only" on public.docs as restrictive
  for all to authenticated using (public.may_use()) with check (public.may_use());

drop policy if exists "approved only" on public.shared;
create policy "approved only" on public.shared as restrictive
  for all to authenticated using (public.may_use()) with check (public.may_use());

-- 3. Delete my account. Removes the person's pages, the trips they shared,
--    their place on other people's trips, their request, and the account itself.
--    Photos are removed by the app first, because storage files can't be deleted from SQL.
create or replace function public.delete_my_account() returns void
language plpgsql security definer set search_path = public, auth as $$
declare me uuid := auth.uid();
        em text := lower(coalesce(auth.jwt()->>'email',''));
begin
  if me is null then raise exception 'Not signed in'; end if;
  delete from public.docs where user_id = me;
  delete from public.shared where owner = me;
  update public.shared set members = array_remove(members, em) where em = any(members);
  delete from public.access where email = em;
  delete from auth.users where id = me;
end $$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

notify pgrst, 'reload schema';
