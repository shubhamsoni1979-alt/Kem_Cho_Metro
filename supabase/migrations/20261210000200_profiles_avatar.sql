-- M1b: avatar config on profiles.
-- Run in Supabase SQL Editor AFTER the M2 migration has created public.profiles.
-- avatar_seed keeps working: the app falls back to it when avatar is missing.

-- True when `a` is {"skin":0-3,"hair_style":0-2,"hair_color":0-3,
-- "outfit":0-4,"mood":0-2,"background":0-4} with whole numbers and no extra keys.
create or replace function public.is_valid_avatar(a jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select jsonb_typeof(a) = 'object'
    and (select count(*) from jsonb_object_keys(a)) = 6
    and coalesce((
      -- coalesce: a missing key counts as invalid, not as "unknown".
      select bool_and(coalesce(
        jsonb_typeof(a -> k) = 'number'
        and (a ->> k) ~ '^[0-9]+$'
        and (a ->> k)::int <= m,
        false
      ))
      from (values
        ('skin', 3), ('hair_style', 2), ('hair_color', 3),
        ('outfit', 4), ('mood', 2), ('background', 4)
      ) as parts(k, m)
    ), false);
$$;

alter table public.profiles
  add column if not exists avatar jsonb not null
    default '{"skin":0,"hair_style":0,"hair_color":0,"outfit":0,"mood":0,"background":0}'::jsonb;

alter table public.profiles
  drop constraint if exists profiles_avatar_valid;
alter table public.profiles
  add constraint profiles_avatar_valid check (public.is_valid_avatar(avatar));

-- Existing RLS on profiles already limits updates to the owner's own row.
