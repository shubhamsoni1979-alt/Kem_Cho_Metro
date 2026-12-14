-- M8: Friends and private chat.
-- Run in Supabase SQL Editor after 20261218000100_safety.sql.
--
--   * Friend requests: send, cancel, accept, decline, unfriend.
--   * At most 20 requests per user per day (counts cancelled ones too).
--   * profiles.receive_requests: 'everyone' or 'nobody' (toggle in M11).
--   * dm_messages: only between accepted friends, never if either blocked.
--     Same message rules as the ride room (word filter, new-user limits,
--     bans, 1 or 3 seconds between messages). Body up to 500 characters.

-- ---------------------------------------------------------------------------
-- Who may send me requests.
-- ---------------------------------------------------------------------------
alter table public.profiles
  add column if not exists receive_requests text not null default 'everyone'
    check (receive_requests in ('everyone', 'nobody'));

create or replace function public.accepts_requests(p_user uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select receive_requests = 'everyone' and not banned
     from public.profiles where id = p_user),
    false
  );
$$;

revoke all on function public.accepts_requests(uuid) from public, anon;
grant execute on function public.accepts_requests(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Friendships: full lifecycle.
-- ---------------------------------------------------------------------------

-- Every request sent, kept even if cancelled, for the daily limit.
create table if not exists public.friend_request_log (
  id         bigint generated always as identity primary key,
  user_id    uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now()
);
create index if not exists friend_request_log_user_idx
  on public.friend_request_log (user_id, created_at desc);
alter table public.friend_request_log enable row level security;
revoke all on public.friend_request_log from anon, authenticated;

create or replace function public.friendships_before_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.from_user := auth.uid();
  new.status := 'pending';
  new.created_at := now();

  if not public.accepts_requests(new.to_user) then
    raise exception 'not_accepting' using errcode = 'P0001';
  end if;

  perform pg_advisory_xact_lock(hashtext('fr:' || new.from_user::text));
  if (
    select count(*) from public.friend_request_log
    where user_id = new.from_user and created_at > now() - interval '1 day'
  ) >= 20 then
    raise exception 'request_limit' using errcode = 'P0001';
  end if;
  insert into public.friend_request_log (user_id) values (new.from_user);

  return new;
end;
$$;

drop trigger if exists friendships_before_insert on public.friendships;
create trigger friendships_before_insert
  before insert on public.friendships
  for each row execute function public.friendships_before_insert();

grant update (status), delete on public.friendships to authenticated;

-- Accept: only the receiver, only pending -> accepted.
drop policy if exists "friendships: accept" on public.friendships;
create policy "friendships: accept" on public.friendships
  for update to authenticated
  using (to_user = (select auth.uid()) and status = 'pending')
  with check (
    status = 'accepted'
    and not public.is_blocked_between(from_user, to_user)
  );

-- Cancel, decline or unfriend: either side can remove the row.
drop policy if exists "friendships: remove" on public.friendships;
create policy "friendships: remove" on public.friendships
  for delete to authenticated
  using ((select auth.uid()) in (from_user, to_user));

create or replace function public.is_friend(a uuid, b uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.friendships
    where status = 'accepted'
      and least(from_user, to_user) = least(a, b)
      and greatest(from_user, to_user) = greatest(a, b)
  );
$$;

revoke all on function public.is_friend(uuid, uuid) from public, anon;
grant execute on function public.is_friend(uuid, uuid) to authenticated;

-- My friends and requests, with the other rider's public profile.
create or replace function public.friend_list()
returns table (
  friendship_id uuid,
  other_id uuid,
  other_name text,
  other_avatar_seed integer,
  other_avatar jsonb,
  status text,
  incoming boolean,
  created_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    f.id,
    p.id,
    p.name,
    p.avatar_seed,
    p.avatar,
    f.status,
    f.to_user = auth.uid(),
    f.created_at
  from public.friendships f
  join public.profiles p
    on p.id = case when f.from_user = auth.uid() then f.to_user else f.from_user end
  where auth.uid() in (f.from_user, f.to_user)
    and not public.is_blocked_between(f.from_user, f.to_user)
  order by f.created_at desc;
$$;

revoke all on function public.friend_list() from public, anon;
grant execute on function public.friend_list() to authenticated;

-- Live updates for requests.
do $$
begin
  alter publication supabase_realtime add table public.friendships;
exception
  when duplicate_object then null;
end;
$$;

-- ---------------------------------------------------------------------------
-- Private messages.
-- ---------------------------------------------------------------------------
create table if not exists public.dm_messages (
  id         uuid primary key default gen_random_uuid(),
  from_user  uuid not null default auth.uid()
               references public.profiles (id) on delete cascade,
  to_user    uuid not null references public.profiles (id) on delete cascade,
  kind       text not null default 'text'
               check (kind in ('text', 'sticker', 'voice')),
  meta       jsonb not null default '{}'::jsonb,
  body       text not null default '',
  created_at timestamptz not null default now(),
  check (from_user <> to_user),
  constraint dm_body_by_kind check (
    (kind = 'text' and char_length(btrim(body)) between 1 and 500)
    or (kind <> 'text' and body = '')
  )
);

create index if not exists dm_messages_pair_idx on public.dm_messages (
  least(from_user, to_user), greatest(from_user, to_user), created_at desc
);
create index if not exists dm_messages_from_idx
  on public.dm_messages (from_user, created_at desc);

create or replace function public.dm_before_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  p record;
  is_new boolean;
  gap interval;
begin
  new.from_user := auth.uid();
  new.created_at := now();
  new.meta := '{}'::jsonb;

  if new.kind = 'sticker' then
    new.body := '';
  elsif new.kind = 'text' then
    new.body := btrim(new.body);
  else
    raise exception 'kind_not_allowed' using errcode = 'P0001';
  end if;

  select banned, created_at into p
  from public.profiles where id = new.from_user;
  if not found then
    raise exception 'no_profile' using errcode = '42501';
  end if;
  if p.banned then
    raise exception 'banned' using errcode = 'P0001';
  end if;

  if new.kind = 'text' and public.has_blocked_words(new.body) then
    raise exception 'blocked_words' using errcode = 'P0001';
  end if;

  is_new := p.created_at > now() - interval '24 hours';
  if is_new and new.body ~* '(https?://|www\.|[a-z0-9-]+\.(com|in|net|org|io|me|co|app|xyz|link|ly|gg|tk)\M)' then
    raise exception 'links_not_allowed' using errcode = 'P0001';
  end if;
  gap := case when is_new then interval '3 seconds' else interval '1 second' end;

  perform pg_advisory_xact_lock(hashtext('dm:' || new.from_user::text));
  if exists (
    select 1 from public.dm_messages m
    where m.from_user = new.from_user and m.created_at > now() - gap
  ) then
    raise exception 'rate_limited' using errcode = 'P0001';
  end if;

  return new;
end;
$$;

drop trigger if exists dm_before_insert on public.dm_messages;
create trigger dm_before_insert
  before insert on public.dm_messages
  for each row execute function public.dm_before_insert();

alter table public.dm_messages enable row level security;
revoke all on public.dm_messages from anon, authenticated;
grant select on public.dm_messages to authenticated;
grant insert (id, to_user, kind, body) on public.dm_messages to authenticated;

-- Read: my conversations with current friends, never with blocked riders.
-- Unfriending closes the chat (history is hidden too).
drop policy if exists "dm: read" on public.dm_messages;
create policy "dm: read" on public.dm_messages
  for select to authenticated
  using (
    (select auth.uid()) in (from_user, to_user)
    and public.is_friend(from_user, to_user)
    and not public.is_blocked_between(from_user, to_user)
  );

drop policy if exists "dm: send" on public.dm_messages;
create policy "dm: send" on public.dm_messages
  for insert to authenticated
  with check (
    from_user = (select auth.uid())
    and public.is_friend(from_user, to_user)
    and not public.is_blocked_between(from_user, to_user)
  );
-- No update or delete policies.

do $$
begin
  alter publication supabase_realtime add table public.dm_messages;
exception
  when duplicate_object then null;
end;
$$;
