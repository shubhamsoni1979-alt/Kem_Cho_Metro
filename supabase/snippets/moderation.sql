-- Moderation snippets. Run in the Supabase SQL Editor (never from the app).

-- Newest reports first.
select * from public.report_review limit 50;

-- Ban a user by nickname (stops chat and new rides; check-ins and
-- Who's here already hide banned users).
update public.profiles set banned = true where lower(name) = lower('NICKNAME');

-- Unban.
update public.profiles set banned = false where lower(name) = lower('NICKNAME');

-- Unhide a message that was hidden by reports.
update public.messages set hidden = false where id = 'MESSAGE-UUID';

-- Add or remove a blocked word (also edit lib/core/utils/word_filter.dart).
insert into public.blocked_words (word)
  values (public.leet_text('newword')) on conflict do nothing;
delete from public.blocked_words where word = public.leet_text('oldword');
