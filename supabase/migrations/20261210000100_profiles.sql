-- M2: profiles, created by the database when a user signs up.
-- Run in Supabase SQL Editor BEFORE 20261210000200_profiles_avatar.sql.

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null
    constraint profiles_name_format check (name ~ '^[A-Za-z0-9_]{3,16}$'),
  avatar_seed int not null default 0
    constraint profiles_avatar_seed_range check (avatar_seed between 0 and 11),
  banned boolean not null default false,
  created_at timestamptz not null default now()
);

-- Nicknames are unique ignoring case ("Riya" and "riya" clash).
create unique index if not exists profiles_name_lower_key
  on public.profiles (lower(name));

-- RLS: signed-in users read everyone's public columns and update only their
-- own row. There is no insert or delete policy: only the trigger inserts.
alter table public.profiles enable row level security;

drop policy if exists "Signed-in users can read profiles" on public.profiles;
create policy "Signed-in users can read profiles"
  on public.profiles for select
  to authenticated
  using (true);

drop policy if exists "Users update their own profile" on public.profiles;
create policy "Users update their own profile"
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- Column privileges: nobody can read or set `banned` from the app, and only
-- the nickname (and, from M1b, the avatar) can be changed.
revoke all on public.profiles from anon, authenticated;
grant select (id, name, avatar_seed, created_at) on public.profiles to authenticated;
grant update (name) on public.profiles to authenticated;

-- Creates the profile from the sign-up metadata. Invalid data aborts the
-- sign-up, so a user can never exist without a valid profile.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text := new.raw_user_meta_data ->> 'nickname';
  v_seed_text text := new.raw_user_meta_data ->> 'avatar_seed';
  v_seed int := 0;
begin
  if v_name is null or v_name !~ '^[A-Za-z0-9_]{3,16}$' then
    raise exception 'invalid nickname';
  end if;
  if v_seed_text ~ '^[0-9]{1,2}$' and v_seed_text::int between 0 and 11 then
    v_seed := v_seed_text::int;
  end if;
  insert into public.profiles (id, name, avatar_seed)
  values (new.id, v_name, v_seed);
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Lets the sign-up screen say "nickname taken" before submitting.
create or replace function public.is_name_available(p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select char_length(p_name) between 3 and 16
    and not exists (
      select 1 from public.profiles where lower(name) = lower(p_name)
    );
$$;

revoke all on function public.is_name_available(text) from public;
grant execute on function public.is_name_available(text) to anon, authenticated;
revoke all on function public.handle_new_user() from public, anon, authenticated;
