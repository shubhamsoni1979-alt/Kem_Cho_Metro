-- M6b: Message kinds (text, sticker, voice) for the ride room.
-- Run in Supabase SQL Editor after 20261216000100_messages.sql.
--
-- All M6 rules stay: active ride needed to read or send, 2-hour window,
-- sender filled by the server, 1 message per second.
-- dm_messages doesn't exist yet; M8 creates it with these columns.
--
--   text:    body 1-300 characters.
--   sticker: the sender's avatar; no body. Drawn from avatar/avatar_seed.
--   voice:   shown only. The app can't record yet, so the server refuses
--            voice messages from clients for now.

alter table public.messages
  add column if not exists kind text not null default 'text'
    check (kind in ('text', 'sticker', 'voice')),
  add column if not exists meta jsonb not null default '{}'::jsonb;

alter table public.messages alter column body set default '';

-- Replace the M6 body check with one that depends on the kind.
alter table public.messages drop constraint if exists messages_body_check;
alter table public.messages drop constraint if exists messages_body_by_kind;
alter table public.messages add constraint messages_body_by_kind check (
  (kind = 'text' and char_length(btrim(body)) between 1 and 300)
  or (kind <> 'text' and body = '')
);

grant insert (kind) on public.messages to authenticated;

-- Same as M6, plus: only text and sticker from clients; meta is never
-- taken from the client.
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
  new.meta := '{}'::jsonb;

  if new.kind = 'sticker' then
    new.body := '';
  elsif new.kind = 'text' then
    new.body := btrim(new.body);
  else
    raise exception 'kind_not_allowed' using errcode = 'P0001';
  end if;

  select name, avatar_seed, avatar into p
  from public.profiles where id = new.user_id;
  if not found then
    raise exception 'no_profile' using errcode = '42501';
  end if;
  new.sender_name := p.name;
  new.avatar_seed := p.avatar_seed;
  new.avatar := p.avatar;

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
