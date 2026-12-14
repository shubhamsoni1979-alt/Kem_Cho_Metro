-- M6: Ride room chat.
-- Run in Supabase SQL Editor after 20261215000100_ride_sessions.sql.
--
-- Rules (enforced here, not in the app):
--   * Read and send only while I have an active ride session.
--   * Messages older than 2 hours are hidden.
--   * Sender name and avatar come from my profile, never from the client.
--   * At most 1 message per second per user.
-- M7 adds: hide messages from users I blocked or who blocked me.

-- True while the caller has a ride session that hasn't expired.
create or replace function public.has_active_ride()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.ride_sessions s
    where s.user_id = auth.uid() and s.expires_at > now()
  );
$$;

revoke all on function public.has_active_ride() from public, anon;
grant execute on function public.has_active_ride() to authenticated;

create table if not exists public.messages (
  -- The app makes the id, so its "sending" copy can be matched to the
  -- saved row. A clash just fails the insert.
  id          uuid primary key default gen_random_uuid(),
  room        text not null default 'ew' check (room = 'ew'),
  user_id     uuid not null default auth.uid()
                references public.profiles (id) on delete cascade,
  sender_name text not null,
  avatar_seed int not null default 0,
  avatar      jsonb,
  body        text not null
                check (char_length(btrim(body)) between 1 and 300),
  created_at  timestamptz not null default now()
);

create index if not exists messages_room_created_idx
  on public.messages (room, created_at desc);
create index if not exists messages_user_created_idx
  on public.messages (user_id, created_at desc);

-- Fills the trusted columns and applies the 1-per-second limit.
create or replace function public.messages_before_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  p record;
begin
  new.user_id := auth.uid();
  new.room := 'ew';
  new.created_at := now();
  new.body := btrim(new.body);

  select name, avatar_seed, avatar into p
  from public.profiles where id = new.user_id;
  if not found then
    raise exception 'no_profile' using errcode = '42501';
  end if;
  new.sender_name := p.name;
  new.avatar_seed := p.avatar_seed;
  new.avatar := p.avatar;

  -- One writer per user at a time, so two fast taps can't both pass.
  perform pg_advisory_xact_lock(hashtext(new.user_id::text));
  if exists (
    select 1 from public.messages m
    where m.user_id = new.user_id
      and m.created_at > now() - interval '1 second'
  ) then
    raise exception 'rate_limited' using errcode = 'P0001';
  end if;

  return new;
end;
$$;

drop trigger if exists messages_before_insert on public.messages;
create trigger messages_before_insert
  before insert on public.messages
  for each row execute function public.messages_before_insert();

alter table public.messages enable row level security;

revoke all on public.messages from anon, authenticated;
grant select on public.messages to authenticated;
grant insert (id, body) on public.messages to authenticated;

drop policy if exists "messages: read during ride" on public.messages;
create policy "messages: read during ride" on public.messages
  for select to authenticated
  using (
    (select public.has_active_ride())
    and created_at > now() - interval '2 hours'
  );

drop policy if exists "messages: send during ride" on public.messages;
create policy "messages: send during ride" on public.messages
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and (select public.has_active_ride())
  );
-- No update or delete policies.

-- Realtime: new rows are pushed to subscribers who pass the read policy.
do $$
begin
  alter publication supabase_realtime add table public.messages;
exception
  when duplicate_object then null;
end;
$$;
