-- My DayTender: shared trips (plan a trip together with family)
-- Run once in Supabase: SQL Editor -> New query -> paste -> Run.

create table if not exists public.shared (
  id          text primary key,
  kind        text not null default 'trip',
  owner       uuid not null default auth.uid() references auth.users(id) on delete cascade,
  owner_email text not null default lower(coalesce(auth.jwt()->>'email','')),
  members     text[] not null default '{}',
  data        jsonb not null,
  updated_at  timestamptz not null default now()
);

alter table public.shared enable row level security;
grant select, insert, update, delete on public.shared to authenticated;

drop policy if exists "owner or member reads" on public.shared;
create policy "owner or member reads" on public.shared for select to authenticated
  using (owner = auth.uid() or lower(auth.jwt()->>'email') = any(members));

drop policy if exists "owner creates" on public.shared;
create policy "owner creates" on public.shared for insert to authenticated
  with check (owner = auth.uid());

drop policy if exists "owner or member edits" on public.shared;
create policy "owner or member edits" on public.shared for update to authenticated
  using (owner = auth.uid() or lower(auth.jwt()->>'email') = any(members))
  with check (owner = auth.uid() or lower(auth.jwt()->>'email') = any(members));

drop policy if exists "owner deletes" on public.shared;
create policy "owner deletes" on public.shared for delete to authenticated
  using (owner = auth.uid());

drop policy if exists "approved only" on public.shared;
create policy "approved only" on public.shared as restrictive for all to authenticated
  using (exists (select 1 from public.access a where a.email = lower(auth.jwt()->>'email') and a.status = 'approved'))
  with check (exists (select 1 from public.access a where a.email = lower(auth.jwt()->>'email') and a.status = 'approved'));

-- Only the owner decides who is on a trip. Anyone else can only take themselves off.
create or replace function public.shared_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare me text := lower(coalesce(auth.jwt()->>'email',''));
begin
  new.members := (select coalesce(array_agg(distinct lower(trim(m))), '{}') from unnest(new.members) m where trim(m) <> '');
  if tg_op = 'UPDATE' then
    new.owner := old.owner;
    new.owner_email := old.owner_email;
    if auth.uid() is distinct from old.owner and new.members is distinct from old.members
       and new.members is distinct from array_remove(old.members, me) then
      raise exception 'Only the person who shared this trip can change who is on it';
    end if;
  end if;
  return new;
end $$;

drop trigger if exists shared_guard on public.shared;
create trigger shared_guard before insert or update on public.shared
  for each row execute function public.shared_guard();

-- Lets someone take a shared trip off their own list.
create or replace function public.leave_shared(sid text) returns void
language sql security definer set search_path = public as $$
  update public.shared set members = array_remove(members, lower(auth.jwt()->>'email')) where id = sid;
$$;
grant execute on function public.leave_shared(text) to authenticated;

notify pgrst, 'reload schema';
