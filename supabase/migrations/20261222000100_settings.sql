-- M11: Settings and privacy.
-- Run in Supabase SQL Editor after 20261221000100_engagement.sql.
--
--   * Riders can change their own ride_quietly and receive_requests.
--   * Both stay private: other riders can't read them, so the app reads its
--     own through my_privacy().
--   * Ride quietly now also hides me from random game matching. ("Who's
--     here" and the station counts already respect it, from M4 and M7.)
--   * receive_requests = 'nobody' is already enforced by the friendships
--     trigger (M8).
--
-- Account deletion needs no SQL: the delete-account Edge Function removes
-- the auth user, and every table cascades from it through profiles.

-- RLS ("Users update their own profile") limits this to my own row.
grant update (ride_quietly, receive_requests) on public.profiles
  to authenticated;

create or replace function public.my_privacy()
returns table (ride_quietly boolean, receive_requests text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.ride_quietly, p.receive_requests
  from public.profiles p
  where p.id = auth.uid();
$$;

revoke all on function public.my_privacy() from public, anon;
grant execute on function public.my_privacy() to authenticated;

-- Used by find_match only: the app must not ask this about other riders.
create or replace function public.rides_quietly(p_user uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select p.ride_quietly from public.profiles p where p.id = p_user),
    false
  );
$$;

revoke all on function public.rides_quietly(uuid)
  from public, anon, authenticated;

-- find_match from M9, plus the two Ride quietly checks. Friend games are
-- not affected.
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
    -- Riding quietly means no random games, in either direction.
    if public.rides_quietly(me) then
      raise exception 'riding_quietly' using errcode = 'P0001';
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
      and not public.rides_quietly(w.x_user)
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
