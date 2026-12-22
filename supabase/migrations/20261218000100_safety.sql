  -- M7: Safety - reports, blocks, word filter, new-user limits, bans.
  -- Run in Supabase SQL Editor after 20261217000100_message_kinds.sql.
  --
  -- Everything here is enforced by the database. The app checks the same
  -- rules first only to give instant feedback.

  -- ---------------------------------------------------------------------------
  -- Blocks
  -- ---------------------------------------------------------------------------
  create table if not exists public.blocks (
    blocker_id uuid not null default auth.uid()
                references public.profiles (id) on delete cascade,
    blocked_id uuid not null references public.profiles (id) on delete cascade,
    created_at timestamptz not null default now(),
    primary key (blocker_id, blocked_id),
    check (blocker_id <> blocked_id)
  );

  alter table public.blocks enable row level security;
  revoke all on public.blocks from anon, authenticated;
  grant select, delete on public.blocks to authenticated;
  grant insert (blocked_id) on public.blocks to authenticated;

  drop policy if exists "blocks: read own" on public.blocks;
  create policy "blocks: read own" on public.blocks
    for select to authenticated using (blocker_id = (select auth.uid()));

  drop policy if exists "blocks: insert own" on public.blocks;
  create policy "blocks: insert own" on public.blocks
    for insert to authenticated with check (blocker_id = (select auth.uid()));

  drop policy if exists "blocks: delete own" on public.blocks;
  create policy "blocks: delete own" on public.blocks
    for delete to authenticated using (blocker_id = (select auth.uid()));

  -- True if either user blocked the other. Runs as owner so it also sees
  -- blocks made against me (which RLS hides from me).
  create or replace function public.is_blocked_between(a uuid, b uuid)
  returns boolean
  language sql
  stable
  security definer
  set search_path = ''
  as $$
    select exists (
      select 1 from public.blocks
      where (blocker_id = a and blocked_id = b)
        or (blocker_id = b and blocked_id = a)
    );
  $$;

  revoke all on function public.is_blocked_between(uuid, uuid) from public, anon;
  grant execute on function public.is_blocked_between(uuid, uuid) to authenticated;

  -- Blocking ends any friendship or pending request between the two.
  create or replace function public.blocks_after_insert()
  returns trigger
  language plpgsql
  security definer
  set search_path = ''
  as $$
  begin
    delete from public.friendships
    where least(from_user, to_user) = least(new.blocker_id, new.blocked_id)
      and greatest(from_user, to_user) = greatest(new.blocker_id, new.blocked_id);
    return new;
  end;
  $$;

  drop trigger if exists blocks_after_insert on public.blocks;
  create trigger blocks_after_insert
    after insert on public.blocks
    for each row execute function public.blocks_after_insert();

  -- No friend requests to or from someone blocked.
  drop policy if exists "friendships: send request" on public.friendships;
  create policy "friendships: send request" on public.friendships
    for insert to authenticated
    with check (
      from_user = (select auth.uid())
      and status = 'pending'
      and not public.is_blocked_between(from_user, to_user)
    );

  -- Who's here: also hide blocked riders, both ways.
  create or replace function public.riders_at_my_station()
  returns table (
    id uuid,
    name text,
    avatar_seed integer,
    avatar jsonb,
    friend_status text
  )
  language sql
  stable
  security definer
  set search_path = ''
  as $$
    with mine as (
      select c.station
      from public.checkins c
      where c.user_id = auth.uid() and c.expires_at > now()
    )
    select
      p.id,
      p.name,
      p.avatar_seed,
      p.avatar,
      coalesce(
        (select case
                  when f.status = 'accepted' then 'friends'
                  when f.from_user = auth.uid() then 'requested'
                  else 'incoming'
                end
        from public.friendships f
        where least(f.from_user, f.to_user) = least(p.id, auth.uid())
          and greatest(f.from_user, f.to_user) = greatest(p.id, auth.uid())),
        'none'
      )
    from public.checkins c
    join mine on mine.station = c.station
    join public.profiles p on p.id = c.user_id
    where c.expires_at > now()
      and p.id <> auth.uid()
      and not p.banned
      and not p.ride_quietly
      and not public.is_blocked_between(auth.uid(), p.id)
    order by c.expires_at desc
    limit 100;
  $$;

  -- ---------------------------------------------------------------------------
  -- Bans: banned users can't read or send messages (has_active_ride is
  -- false for them) and start-ride refuses them.
  -- ---------------------------------------------------------------------------
  create or replace function public.has_active_ride()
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
      where s.user_id = auth.uid()
        and s.expires_at > now()
        and not p.banned
    );
  $$;

  -- ---------------------------------------------------------------------------
  -- Word filter. Keep this list in step with lib/core/utils/word_filter.dart.
  -- Words are stored lowercase, as spelled. Edit with:
  --   insert into public.blocked_words (word)
  --     values (public.leet_text('newword')) on conflict do nothing;
  -- ---------------------------------------------------------------------------

  -- Lowercase, undo leetspeak, collapse repeated letters ("fuuuck" -> "fuck").
  create or replace function public.leet_text(t text)
  returns text
  language sql
  immutable
  set search_path = ''
  as $$
    select translate(lower(coalesce(t, '')), '013457@$!', 'oieastasi');
  $$;

  create or replace function public.normalize_text(t text)
  returns text
  language sql
  immutable
  set search_path = ''
  as $$
    select regexp_replace(public.leet_text(t), '(.)\1+', '\1', 'g');
  $$;

  create table if not exists public.blocked_words (
    word text primary key
  );
  alter table public.blocked_words enable row level security;
  revoke all on public.blocked_words from anon, authenticated;
  -- No policies: only the database itself reads this list.

  -- Tokens that look like a blocked word after collapsing letters but are
  -- harmless ("Niger" vs a slur). Exact spellings are still caught.
  create table if not exists public.allowed_words (
    word text primary key
  );
  alter table public.allowed_words enable row level security;
  revoke all on public.allowed_words from anon, authenticated;

  insert into public.allowed_words (word) values ('niger') on conflict do nothing;

  insert into public.blocked_words (word)
  select public.leet_text(w) from (values
    -- English
    ('fuck'), ('fucker'), ('fucking'), ('fucked'), ('motherfucker'), ('shit'), ('shitty'), ('bullshit'), ('bitch'), ('bitches'), ('bastard'), ('asshole'), ('dickhead'), ('cunt'), ('whore'), ('slut'), ('nigger'), ('nigga'), ('faggot'), ('fag'), ('retard'), ('pussy'), ('cock'), ('wanker'), ('twat'),
    -- Hinglish / Hindi (Latin)
    ('chutiya'), ('chutia'), ('chootiya'), ('madarchod'), ('madarchodd'), ('maderchod'), ('behenchod'), ('bhenchod'), ('benchod'), ('bahenchod'), ('bhosdike'), ('bhosdi'), ('bhosda'), ('gandu'), ('gaandu'), ('randi'), ('harami'), ('haramkhor'), ('lund'), ('lauda'), ('loda'), ('lodu'), ('chodu'), ('bsdk'), ('mc'), ('bc'), ('kutti'), ('tatte'), ('jhaant'),
    -- Hindi (Devanagari)
    ('चूतिया'), ('चुतिया'), ('मादरचोद'), ('बहनचोद'), ('भोसड़ी'), ('भोसडी'), ('गांडू'), ('रंडी'), ('हरामी'), ('लौड़ा'), ('लोडा'), ('कुत्ती'), ('कमीना'),
    -- Gujarati
    ('ચૂતિયા'), ('ચુતિયા'), ('માદરચોદ'), ('બહેનચોદ'), ('ભોસડી'), ('ભોસડીના'), ('રંડી'), ('હરામી'), ('લોડુ'), ('લવડા'), ('ચોદુ'), ('હરામખોર')
  ) as v(w)
  on conflict do nothing;

  -- Same rules as WordFilter.containsBlocked in the app:
  --   * lowercase and undo leetspeak; split on anything that isn't a letter
  --     or digit; join runs of single letters ("f u c k" -> "fuck");
  --   * a token matches a word if it is spelled the same, or if both are the
  --     same after collapsing repeated letters (unless that collapsed form
  --     is in allowed_words);
  --   * words of 6+ letters (collapsed) also match inside longer text.
  create or replace function public.has_blocked_words(t text)
  returns boolean
  language plpgsql
  stable
  security definer
  set search_path = ''
  as $$
  declare
    raw text[];
    tokens text[] := '{}';
    buffer text := '';
    tok text;
    squashed text;
  begin
    raw := regexp_split_to_array(
      public.leet_text(t),
      '[^[:alpha:][:digit:]ऀ-ॿ઀-૿]+'
    );
    foreach tok in array raw || array['']::text[] loop
      if char_length(tok) = 1 then
        buffer := buffer || tok;
      else
        if char_length(buffer) > 1 then
          tokens := tokens || buffer;
        end if;
        buffer := '';
        if char_length(tok) > 1 then
          tokens := tokens || tok;
        end if;
      end if;
    end loop;

    squashed := public.normalize_text(array_to_string(tokens, ''));

    return exists (
      select 1
      from public.blocked_words b
      cross join lateral (select public.normalize_text(b.word) as nw) n
      where b.word = any (tokens)
        or (
          n.nw in (select public.normalize_text(tk) from unnest(tokens) tk)
          and n.nw not in (select word from public.allowed_words)
        )
        or (char_length(n.nw) >= 6 and position(n.nw in squashed) > 0)
    );
  end;
  $$;

  -- ---------------------------------------------------------------------------
  -- Messages: hidden flag, word filter, new-user limits, bans, blocks.
  -- ---------------------------------------------------------------------------
  alter table public.messages
    add column if not exists hidden boolean not null default false;

  create or replace function public.messages_before_insert()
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
    new.user_id := auth.uid();
    new.room := 'ew';
    new.created_at := now();
    new.meta := '{}'::jsonb;
    new.hidden := false;

    if new.kind = 'sticker' then
      new.body := '';
    elsif new.kind = 'text' then
      new.body := btrim(new.body);
    else
      raise exception 'kind_not_allowed' using errcode = 'P0001';
    end if;

    select name, avatar_seed, avatar, banned, created_at into p
    from public.profiles where id = new.user_id;
    if not found then
      raise exception 'no_profile' using errcode = '42501';
    end if;
    if p.banned then
      raise exception 'banned' using errcode = 'P0001';
    end if;
    new.sender_name := p.name;
    new.avatar_seed := p.avatar_seed;
    new.avatar := p.avatar;

    if new.kind = 'text' and public.has_blocked_words(new.body) then
      raise exception 'blocked_words' using errcode = 'P0001';
    end if;

    -- First 24 hours: no links, one message every 3 seconds.
    is_new := p.created_at > now() - interval '24 hours';
    if is_new and new.body ~* '(https?://|www\.|[a-z0-9-]+\.(com|in|net|org|io|me|co|app|xyz|link|ly|gg|tk)\M)' then
      raise exception 'links_not_allowed' using errcode = 'P0001';
    end if;
    gap := case when is_new then interval '3 seconds' else interval '1 second' end;

    perform pg_advisory_xact_lock(hashtext(new.user_id::text));
    if exists (
      select 1 from public.messages m
      where m.user_id = new.user_id and m.created_at > now() - gap
    ) then
      raise exception 'rate_limited' using errcode = 'P0001';
    end if;

    return new;
  end;
  $$;

  drop policy if exists "messages: read during ride" on public.messages;
  create policy "messages: read during ride" on public.messages
    for select to authenticated
    using (
      (select public.has_active_ride())
      and created_at > now() - interval '2 hours'
      and not hidden
      and not public.is_blocked_between((select auth.uid()), user_id)
    );

  -- ---------------------------------------------------------------------------
  -- Reports. Three reports from different users hide a message.
  -- ---------------------------------------------------------------------------
  create table if not exists public.reports (
    id             bigint generated always as identity primary key,
    reporter_id    uuid not null default auth.uid()
                    references public.profiles (id) on delete cascade,
    target_user_id uuid not null references public.profiles (id) on delete cascade,
    message_id     uuid references public.messages (id) on delete set null,
    reason         text not null
                    check (reason in ('abuse', 'spam', 'sexual', 'threat', 'other')),
    created_at     timestamptz not null default now(),
    check (reporter_id <> target_user_id)
  );

  -- One report per person per message.
  create unique index if not exists reports_one_per_message_idx
    on public.reports (reporter_id, message_id) where message_id is not null;
  create index if not exists reports_created_idx on public.reports (created_at desc);

  alter table public.reports enable row level security;
  revoke all on public.reports from anon, authenticated;
  grant insert (target_user_id, message_id, reason) on public.reports to authenticated;

  drop policy if exists "reports: insert own" on public.reports;
  create policy "reports: insert own" on public.reports
    for insert to authenticated
    with check (reporter_id = (select auth.uid()));
  -- No select policy: reporters can't read reports.

  -- The reported user is always the message's author, whatever the client says.
  create or replace function public.reports_before_insert()
  returns trigger
  language plpgsql
  security definer
  set search_path = ''
  as $$
  declare
    author uuid;
  begin
    new.reporter_id := auth.uid();
    new.created_at := now();
    if new.message_id is not null then
      select user_id into author from public.messages where id = new.message_id;
      if author is null then
        raise exception 'message_not_found' using errcode = 'P0001';
      end if;
      new.target_user_id := author;
    end if;
    return new;
  end;
  $$;

  drop trigger if exists reports_before_insert on public.reports;
  create trigger reports_before_insert
    before insert on public.reports
    for each row execute function public.reports_before_insert();

  create or replace function public.reports_after_insert()
  returns trigger
  language plpgsql
  security definer
  set search_path = ''
  as $$
  begin
    if new.message_id is not null and (
      select count(distinct reporter_id) from public.reports
      where message_id = new.message_id
    ) >= 3 then
      update public.messages set hidden = true where id = new.message_id;
    end if;
    return new;
  end;
  $$;

  drop trigger if exists reports_after_insert on public.reports;
  create trigger reports_after_insert
    after insert on public.reports
    for each row execute function public.reports_after_insert();

  -- For you, in the dashboard: newest reports first. Not exposed to the app.
  create or replace view public.report_review as
  select
    r.created_at,
    r.reason,
    reporter.name as reporter,
    target.name as reported_user,
    target.banned as reported_user_banned,
    m.body as message,
    m.hidden as message_hidden,
    (select count(distinct r2.reporter_id) from public.reports r2
      where r2.message_id = r.message_id) as reports_on_message,
    (select count(*) from public.reports r3
      where r3.target_user_id = r.target_user_id) as reports_on_user,
    r.target_user_id,
    r.message_id
  from public.reports r
  join public.profiles reporter on reporter.id = r.reporter_id
  join public.profiles target on target.id = r.target_user_id
  left join public.messages m on m.id = r.message_id
  order by r.created_at desc;

  revoke all on public.report_review from anon, authenticated;

