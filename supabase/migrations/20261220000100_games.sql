-- M9: Quick game (tic-tac-toe).
-- Run in Supabase SQL Editor after 20261219000100_friends_dm.sql.
--
--   * games: one row per game. Only the players (and an invited friend)
--     can read it. Nobody writes to it directly: every change goes through
--     the functions below, which check the rules. The server alone decides
--     wins and draws.
--   * find_match(): pairs me with a random rider on an active ride (or
--     waits in the pool), or plays a friend.
--   * play_move(), leave_game(), claim_timeout(), rematch().

create table if not exists public.games (
  id          uuid primary key default gen_random_uuid(),
  x_user      uuid not null references public.profiles (id) on delete cascade,
  o_user      uuid references public.profiles (id) on delete cascade,
  -- A friend game: the friend who may join. Null for random games.
  invited     uuid references public.profiles (id) on delete cascade,
  -- Cells 0-8, row by row: '.' empty, 'X' or 'O'.
  board       text not null default '.........'
                check (board ~ '^[.XO]{9}$'),
  turn        text not null default 'X' check (turn in ('X', 'O')),
  winner      text check (winner in ('X', 'O', 'draw')),
  -- The three winning cells, for the highlight.
  win_line    smallint[],
  status      text not null default 'waiting'
                check (status in ('waiting', 'playing', 'done')),
  -- How it ended: line, draw, left (a player left) or timeout.
  end_reason  text check (end_reason in ('line', 'draw', 'left', 'timeout')),
  -- Set when a player asks for a rematch: the new game.
  rematch_id  uuid references public.games (id) on delete set null,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  check (o_user is null or o_user <> x_user)
);

create index if not exists games_waiting_idx
  on public.games (created_at) where status = 'waiting';
create index if not exists games_x_idx on public.games (x_user);
create index if not exists games_o_idx on public.games (o_user);
create index if not exists games_invited_idx on public.games (invited);

alter table public.games enable row level security;
revoke all on public.games from anon, authenticated;
grant select on public.games to authenticated;

drop policy if exists "games: players read" on public.games;
create policy "games: players read" on public.games
  for select to authenticated
  using ((select auth.uid()) in (x_user, o_user, invited));
-- No insert, update or delete policies: only the functions below write.

do $$
begin
  alter publication supabase_realtime add table public.games;
exception
  when duplicate_object then null;
end;
$$;

-- Is [p_user] on an active ride and not banned?
create or replace function public.rider_on_ride(p_user uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.ride_sessions s
    join public.profiles p on p.id = s.user_id
    where s.user_id = p_user and s.expires_at > now() and not p.banned
  );
$$;

revoke all on function public.rider_on_ride(uuid) from public, anon, authenticated;

-- Checks the caller may play at all; returns their id.
create or replace function public.game_player()
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if exists (select 1 from public.profiles where id = me and banned) then
    raise exception 'banned' using errcode = 'P0001';
  end if;
  return me;
end;
$$;

revoke all on function public.game_player() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- find_match: random rider (p_friend null) or a friend.
-- ---------------------------------------------------------------------------
create or replace function public.find_match(p_friend uuid default null)
returns public.games
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  me uuid := public.game_player();
  g public.games;
begin
  if p_friend is null then
    if not public.rider_on_ride(me) then
      raise exception 'no_ride' using errcode = 'P0001';
    end if;

    -- Join the oldest open game from another rider still on a ride.
    -- SKIP LOCKED: two riders searching at once never grab the same game.
    select * into g
    from public.games w
    where w.status = 'waiting'
      and w.invited is null
      and w.x_user <> me
      and w.created_at > now() - interval '5 minutes'
      and public.rider_on_ride(w.x_user)
      and not public.is_blocked_between(me, w.x_user)
    order by w.created_at
    limit 1
    for update skip locked;

    if found then
      -- My own open game, if any, is no longer needed.
      delete from public.games
      where x_user = me and status = 'waiting' and invited is null;
      update public.games
      set o_user = me, status = 'playing', updated_at = now()
      where id = g.id
      returning * into g;
      return g;
    end if;

    -- Nobody waiting: keep (or open) my own game in the pool.
    select * into g from public.games
    where x_user = me and status = 'waiting' and invited is null
      and created_at > now() - interval '5 minutes'
    limit 1;
    if found then
      return g;
    end if;
    delete from public.games
    where x_user = me and status = 'waiting' and invited is null;
    insert into public.games (x_user) values (me) returning * into g;
    return g;
  end if;

  -- A friend game.
  if not public.is_friend(me, p_friend)
     or public.is_blocked_between(me, p_friend) then
    raise exception 'not_friends' using errcode = 'P0001';
  end if;

  -- They already invited me: join.
  select * into g from public.games
  where x_user = p_friend and invited = me and status = 'waiting'
  order by created_at desc
  limit 1
  for update skip locked;
  if found then
    update public.games
    set o_user = me, status = 'playing', updated_at = now()
    where id = g.id
    returning * into g;
    return g;
  end if;

  -- My invite to them, or a new one.
  select * into g from public.games
  where x_user = me and invited = p_friend and status = 'waiting'
  limit 1;
  if found then
    return g;
  end if;
  insert into public.games (x_user, invited) values (me, p_friend)
  returning * into g;
  return g;
end;
$$;

revoke all on function public.find_match(uuid) from public, anon;
grant execute on function public.find_match(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- play_move: the server checks turn, cell and state, then decides the result.
-- ---------------------------------------------------------------------------
create or replace function public.play_move(p_game uuid, p_cell integer)
returns public.games
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  me uuid := public.game_player();
  g public.games;
  mark text;
  b text;
  lines constant smallint[][] := array[
    [0, 1, 2], [3, 4, 5], [6, 7, 8],
    [0, 3, 6], [1, 4, 7], [2, 5, 8],
    [0, 4, 8], [2, 4, 6]
  ];
  i integer;
  a text;
begin
  select * into g from public.games where id = p_game for update;
  if not found or me not in (g.x_user, coalesce(g.o_user, g.x_user)) then
    raise exception 'no_game' using errcode = 'P0001';
  end if;
  if g.status <> 'playing' then
    raise exception 'game_over' using errcode = 'P0001';
  end if;
  mark := case when me = g.x_user then 'X' else 'O' end;
  if g.turn <> mark then
    raise exception 'not_your_turn' using errcode = 'P0001';
  end if;
  if p_cell is null or p_cell not between 0 and 8 then
    raise exception 'bad_cell' using errcode = 'P0001';
  end if;
  if substr(g.board, p_cell + 1, 1) <> '.' then
    raise exception 'cell_taken' using errcode = 'P0001';
  end if;

  b := overlay(g.board placing mark from p_cell + 1 for 1);
  g.board := b;
  g.turn := case when mark = 'X' then 'O' else 'X' end;
  g.updated_at := now();

  for i in 1 .. 8 loop
    a := substr(b, lines[i][1] + 1, 1);
    if a <> '.'
       and a = substr(b, lines[i][2] + 1, 1)
       and a = substr(b, lines[i][3] + 1, 1) then
      g.winner := a;
      g.win_line := array[lines[i][1], lines[i][2], lines[i][3]];
      g.status := 'done';
      g.end_reason := 'line';
      exit;
    end if;
  end loop;

  if g.winner is null and position('.' in b) = 0 then
    g.winner := 'draw';
    g.status := 'done';
    g.end_reason := 'draw';
  end if;

  update public.games
  set board = g.board, turn = g.turn, winner = g.winner,
      win_line = g.win_line, status = g.status, end_reason = g.end_reason,
      updated_at = g.updated_at
  where id = g.id
  returning * into g;
  return g;
end;
$$;

revoke all on function public.play_move(uuid, integer) from public, anon;
grant execute on function public.play_move(uuid, integer) to authenticated;

-- ---------------------------------------------------------------------------
-- leave_game: an open game is removed; a running game goes to the other side.
-- ---------------------------------------------------------------------------
create or replace function public.leave_game(p_game uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  g public.games;
begin
  select * into g from public.games where id = p_game for update;
  if not found or me is null or me not in (g.x_user, coalesce(g.o_user, g.x_user)) then
    return;
  end if;
  if g.status = 'waiting' then
    delete from public.games where id = g.id;
  elsif g.status = 'playing' then
    update public.games
    set status = 'done',
        winner = case when me = g.x_user then 'O' else 'X' end,
        end_reason = 'left',
        updated_at = now()
    where id = g.id;
  end if;
end;
$$;

revoke all on function public.leave_game(uuid) from public, anon;
grant execute on function public.leave_game(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- claim_timeout: the opponent hasn't moved for 60 seconds on their turn.
-- ---------------------------------------------------------------------------
create or replace function public.claim_timeout(p_game uuid)
returns public.games
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  me uuid := public.game_player();
  g public.games;
  mark text;
begin
  select * into g from public.games where id = p_game for update;
  if not found or me not in (g.x_user, coalesce(g.o_user, g.x_user)) then
    raise exception 'no_game' using errcode = 'P0001';
  end if;
  if g.status <> 'playing' then
    raise exception 'game_over' using errcode = 'P0001';
  end if;
  mark := case when me = g.x_user then 'X' else 'O' end;
  if g.turn = mark or g.updated_at > now() - interval '60 seconds' then
    raise exception 'too_early' using errcode = 'P0001';
  end if;
  update public.games
  set status = 'done', winner = mark, end_reason = 'timeout',
      updated_at = now()
  where id = g.id
  returning * into g;
  return g;
end;
$$;

revoke all on function public.claim_timeout(uuid) from public, anon;
grant execute on function public.claim_timeout(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- rematch: the first player to ask opens a new game (sides swapped) for the
-- other; the second joins it.
-- ---------------------------------------------------------------------------
create or replace function public.rematch(p_game uuid)
returns public.games
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  me uuid := public.game_player();
  g public.games;
  other uuid;
  n public.games;
begin
  select * into g from public.games where id = p_game for update;
  if not found or g.o_user is null or me not in (g.x_user, g.o_user) then
    raise exception 'no_game' using errcode = 'P0001';
  end if;
  if g.status <> 'done' then
    raise exception 'not_over' using errcode = 'P0001';
  end if;
  other := case when me = g.x_user then g.o_user else g.x_user end;
  if public.is_blocked_between(me, other) then
    raise exception 'blocked' using errcode = 'P0001';
  end if;

  if g.rematch_id is not null then
    select * into n from public.games where id = g.rematch_id for update;
    if found and n.status = 'waiting' and n.invited = me then
      update public.games
      set o_user = me, status = 'playing', updated_at = now()
      where id = n.id
      returning * into n;
      return n;
    end if;
    if found and me in (n.x_user, coalesce(n.o_user, n.x_user)) then
      return n;
    end if;
  end if;

  insert into public.games (x_user, invited) values (me, other)
  returning * into n;
  update public.games set rematch_id = n.id where id = g.id;
  return n;
end;
$$;

revoke all on function public.rematch(uuid) from public, anon;
grant execute on function public.rematch(uuid) to authenticated;
