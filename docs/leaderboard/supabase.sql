-- Bubblop leaderboards on Supabase.
-- Paste all of this into the project's SQL Editor and press Run (see SETUP.md).
-- Running it again is safe: it only adds what is missing and replaces the functions.
--
-- Players never touch the tables. Row Level Security is on with no policies,
-- so the app's public key can only call the functions below. Each player has
-- a random id and a secret kept on their phone (only a hash of the secret is
-- stored here); every change needs both.

create extension if not exists pgcrypto with schema extensions;

create table if not exists public.players (
  id uuid primary key default gen_random_uuid(),
  secret_hash text not null,
  name text not null,
  name_key text not null unique,          -- lower(name): names are unique ignoring case
  avatar text not null default 'ball',
  frame text not null default '',
  medals text not null default '',        -- one tier digit (0-4) per medal, in the app's order
  medal_points int not null default 0,    -- the digits added up (the Medals board)
  stars int not null default 0,
  levels int not null default 0,
  best int not null default 0,            -- Classic best score
  week int not null default 0,            -- the week week_points belong to
  week_points int not null default 0,
  last_week int not null default 0,
  last_week_points int not null default 0,
  hidden boolean not null default false,  -- reported 3+ times: off the boards until checked
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.reports (
  id bigserial primary key,
  reporter uuid not null references public.players(id) on delete cascade,
  target uuid not null references public.players(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (reporter, target)
);

-- Words a name may not contain (checked without case, look-alike numbers
-- turned into letters). Add more any time:
--   insert into public.banned_words values ('word');
create table if not exists public.banned_words (word text primary key);
insert into public.banned_words (word) values
  ('fuck'), ('shit'), ('bitch'), ('cunt'), ('dick'), ('cock'), ('pussy'), ('penis'), ('vagina'),
  ('sex'), ('porn'), ('nude'), ('nigg'), ('fag'), ('retard'), ('whore'), ('slut'), ('rape'),
  ('nazi'), ('hitler'), ('suicide'), ('boob'), ('tits'), ('asshole'), ('bastard'), ('piss'),
  ('wank'), ('twat'), ('admin'), ('moderator'), ('bubblop')
on conflict do nothing;

alter table public.players enable row level security;
alter table public.reports enable row level security;
alter table public.banned_words enable row level security;

create index if not exists players_week on public.players (week, week_points desc);
create index if not exists players_stars on public.players (stars desc);
create index if not exists players_best on public.players (best desc);

-- Added with medals: safe to run on an older table.
alter table public.players add column if not exists medals text not null default '';
alter table public.players add column if not exists medal_points int not null default 0;
-- Taken off the boards from the control page: stays off after a new name.
alter table public.players add column if not exists blocked boolean not null default false;
create index if not exists players_medals on public.players (medal_points desc);

-- Weeks counted from Monday 29 December 2025, like the app (progress/daily.dart).
create or replace function public._week_now() returns int
language sql stable as $$
  select ((current_date - date '2025-12-29') / 7)::int;
$$;

create or replace function public._hash(p_secret text) returns text
language sql immutable as $$
  select encode(extensions.digest(p_secret, 'sha256'), 'hex');
$$;

-- null when the name is fine, else why not.
create or replace function public._name_problem(p_name text) returns text
language plpgsql stable as $$
declare
  plain text := translate(lower(p_name), '013457_', 'oieast');
begin
  -- Letters of any language (like the app, online/names.dart); 2 are enough
  -- outside the Latin alphabet.
  if p_name is null or p_name !~ '^[[:alnum:]_\u0900-\u0DFF\u0E00-\u0E7F]{2,14}$' then return 'bad_name'; end if;
  if p_name ~ '^[A-Za-z0-9_]{0,2}$' then return 'bad_name'; end if;
  if exists (select 1 from public.banned_words w where position(w.word in plain) > 0) then return 'bad_name'; end if;
  return null;
end $$;

create or replace function public._auth(p_id uuid, p_secret text) returns boolean
language sql stable as $$
  select exists (select 1 from public.players where id = p_id and secret_hash = public._hash(p_secret));
$$;

-- Starts a new week for a player if theirs is over.
create or replace function public._roll_week(p_id uuid) returns void
language plpgsql as $$
declare
  w int := public._week_now();
begin
  update public.players
     set last_week = week, last_week_points = week_points, week = w, week_points = 0
   where id = p_id and week <> w;
end $$;

create or replace function public.register(p_name text, p_avatar text) returns json
language plpgsql security definer set search_path = public, extensions as $$
declare
  problem text := public._name_problem(p_name);
  secret text := encode(extensions.gen_random_bytes(18), 'hex');
  new_id uuid;
begin
  if problem is not null then return json_build_object('error', problem); end if;
  if exists (select 1 from public.players where name_key = lower(p_name)) then
    return json_build_object('error', 'taken');
  end if;
  insert into public.players (secret_hash, name, name_key, avatar, week)
  values (public._hash(secret), p_name, lower(p_name), left(coalesce(p_avatar, 'ball'), 20), public._week_now())
  returning id into new_id;
  return json_build_object('id', new_id, 'secret', secret);
exception when unique_violation then
  return json_build_object('error', 'taken');
end $$;

create or replace function public.rename(p_id uuid, p_secret text, p_name text) returns json
language plpgsql security definer set search_path = public, extensions as $$
declare
  problem text := public._name_problem(p_name);
begin
  if not public._auth(p_id, p_secret) then return json_build_object('error', 'unknown'); end if;
  if problem is not null then return json_build_object('error', problem); end if;
  if exists (select 1 from public.players where name_key = lower(p_name) and id <> p_id) then
    return json_build_object('error', 'taken');
  end if;
  update public.players set name = p_name, name_key = lower(p_name), hidden = blocked, updated_at = now() where id = p_id;
  delete from public.reports where target = p_id;
  return json_build_object('ok', true);
exception when unique_violation then
  return json_build_object('error', 'taken');
end $$;

-- The player's best numbers. Each only ever goes up, and each has a sensible
-- ceiling, so a broken or tampered app can't post silly scores.
-- The older submit (before medals) is replaced, not overloaded.
drop function if exists public.submit(uuid, text, int, int, int, int, int, text, text);

create or replace function public.submit(
  p_id uuid, p_secret text,
  p_stars int, p_levels int, p_best int, p_week int, p_week_points int,
  p_avatar text, p_frame text, p_medals text default ''
) returns json
language plpgsql security definer set search_path = public, extensions as $$
declare
  w int := public._week_now();
  m text := left(regexp_replace(coalesce(p_medals, ''), '[^0-4]', '0', 'g'), 20);
begin
  if not public._auth(p_id, p_secret) then return json_build_object('error', 'unknown'); end if;
  perform public._roll_week(p_id);
  update public.players set
    stars = greatest(stars, least(coalesce(p_stars, 0), 3000)),
    levels = greatest(levels, least(coalesce(p_levels, 0), 1500)),
    best = greatest(best, least(coalesce(p_best, 0), 5000000)),
    week_points = case when p_week = w then greatest(week_points, least(coalesce(p_week_points, 0), 5000000)) else week_points end,
    avatar = left(coalesce(p_avatar, avatar), 20),
    frame = left(coalesce(p_frame, frame), 20),
    medals = m,
    medal_points = (select coalesce(sum(d::int), 0) from regexp_split_to_table(m, '') d where d <> ''),
    updated_at = now()
  where id = p_id;
  return json_build_object('ok', true);
end $$;

create or replace function public._value(p public.players, p_board text) returns int
language sql stable as $$
  select case p_board
    when 'week' then case when p.week = public._week_now() then p.week_points else 0 end
    when 'stars' then p.stars
    when 'medals' then p.medal_points
    else p.best end;
$$;

create or replace function public.top(p_board text, p_limit int default 50) returns json
language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(r order by r.rank), '[]'::json) from (
    select rank() over (order by public._value(p, p_board) desc)::int as rank,
           p.name, p.avatar, p.frame, p.medals, p.levels, p.stars, p.best,
           public._value(p, p_board) as value
      from public.players p
     where not p.hidden and public._value(p, p_board) > 0
     order by public._value(p, p_board) desc, p.updated_at
     limit least(greatest(coalesce(p_limit, 50), 1), 100)
  ) r;
$$;

create or replace function public.my_rank(p_id uuid, p_board text) returns json
language plpgsql stable security definer set search_path = public as $$
declare
  me public.players;
  v int;
  above public.players;
begin
  select * into me from public.players where id = p_id;
  if not found then return json_build_object('error', 'unknown'); end if;
  v := public._value(me, p_board);
  if v <= 0 then return json_build_object('rank', null, 'value', 0); end if;
  select * into above from public.players p
   where not p.hidden and public._value(p, p_board) > v
   order by public._value(p, p_board) asc limit 1;
  return json_build_object(
    'rank', 1 + (select count(*) from public.players p where not p.hidden and public._value(p, p_board) > v),
    'value', v,
    'ahead_name', above.name,
    'ahead_value', case when above.id is null then null else public._value(above, p_board) end
  );
end $$;

-- Where the player finished last week (for the prize on Monday).
create or replace function public.last_week(p_id uuid) returns json
language plpgsql stable security definer set search_path = public as $$
declare
  lw int := public._week_now() - 1;
  mine int;
begin
  select case when week = lw then week_points when last_week = lw then last_week_points else 0 end
    into mine from public.players where id = p_id;
  if mine is null then return json_build_object('error', 'unknown'); end if;
  if mine <= 0 then return json_build_object('week', lw, 'rank', null, 'points', 0); end if;
  return json_build_object(
    'week', lw,
    'points', mine,
    'rank', 1 + (select count(*) from public.players p where not p.hidden and
      (case when p.week = lw then p.week_points when p.last_week = lw then p.last_week_points else 0 end) > mine)
  );
end $$;

-- Three different players reporting a name hide it until it is checked
-- (on the control page, or in the Table Editor: players.hidden = false).
create or replace function public.report(p_id uuid, p_secret text, p_name text) returns json
language plpgsql security definer set search_path = public, extensions as $$
declare
  target_id uuid;
begin
  if not public._auth(p_id, p_secret) then return json_build_object('error', 'unknown'); end if;
  select id into target_id from public.players where name_key = lower(p_name);
  if target_id is null or target_id = p_id then return json_build_object('ok', true); end if;
  insert into public.reports (reporter, target) values (p_id, target_id) on conflict do nothing;
  update public.players set hidden = true
   where id = target_id and (select count(*) from public.reports where target = target_id) >= 3;
  return json_build_object('ok', true);
end $$;

-- Takes the player off the boards for good (from "Delete my name").
create or replace function public.delete_player(p_id uuid, p_secret text) returns json
language plpgsql security definer set search_path = public, extensions as $$
begin
  if not public._auth(p_id, p_secret) then return json_build_object('error', 'unknown'); end if;
  delete from public.players where id = p_id;
  return json_build_object('ok', true);
end $$;

-- Only the public functions can be called by the app.
revoke all on function public._week_now, public._hash, public._name_problem, public._auth, public._roll_week from public, anon, authenticated;
grant execute on function public.register, public.rename, public.submit, public.top, public.my_rank,
  public.last_week, public.report, public.delete_player to anon;


-- ---------------------------------------------------------------------------
-- The control page (docs/studio): letters and gifts for players, game
-- settings, and looking after names. Only the people in public.admins can use
-- it, signed in with a password AND a code from their phone; the check is made
-- here, in the database, for every single call, so the page holds no secrets.
-- ---------------------------------------------------------------------------

create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

-- The studio account, once it has been added under Authentication > Users.
-- Run this file again if you add it later.
insert into public.admins (user_id)
select id from auth.users where lower(email) = 'elishakov.studio@gmail.com' and email_confirmed_at is not null
on conflict do nothing;

-- A letter to one player (player), to some players (grp 'new', 'away' or 'top',
-- listed in letters_to), to everyone who has joined by then (grp 'all') or to
-- everyone and whoever joins later too (grp 'future'), with an optional gift.
-- An update letter (build > 0) shows only in older versions of the game.
create table if not exists public.letters (
  id bigserial primary key,
  player uuid references public.players(id) on delete cascade,
  title text not null,
  body text not null default '',
  coins int not null default 0,
  item text not null default '',          -- a PowerUp name in the app
  item_count int not null default 0,
  grp text not null default 'all',
  build int not null default 0,           -- the new version's build number
  phone text not null default '',         -- 'android' or 'ios': only there
  created_at timestamptz not null default now(),
  starts_at timestamptz not null default now(),
  ends_at timestamptz not null
);

create table if not exists public.letters_to (
  letter bigint not null references public.letters(id) on delete cascade,
  player uuid not null references public.players(id) on delete cascade,
  primary key (letter, player)
);

create table if not exists public.letters_opened (
  letter bigint not null references public.letters(id) on delete cascade,
  player uuid not null references public.players(id) on delete cascade,
  opened_at timestamptz not null default now(),
  primary key (letter, player)
);

-- One row: what the game asks for when it opens.
create table if not exists public.game_settings (
  only_row boolean primary key default true check (only_row),
  crew boolean not null default true,     -- the bots on Ranks
  coin_boost int not null default 1 check (coin_boost between 1 and 3),
  boost_ends timestamptz,
  sale int not null default 0 check (sale between 0 and 75),  -- percent off boosters and level skips
  sale_ends timestamptz,
  prizes int[] not null default '{500,300,200,100}'  -- weekly: 1st, 2nd, 3rd, 4th-10th
);
insert into public.game_settings default values on conflict do nothing;

-- What was done on the control page, and when.
create table if not exists public.studio_log (
  id bigserial primary key,
  at timestamptz not null default now(),
  what text not null
);

alter table public.studio_log enable row level security;
alter table public.admins enable row level security;
alter table public.letters enable row level security;
alter table public.letters_to enable row level security;
alter table public.letters_opened enable row level security;
alter table public.game_settings enable row level security;
create index if not exists letters_player on public.letters (player);

create or replace function public._settings() returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
    'crew', crew,
    'boost', case when boost_ends > now() then coin_boost else 1 end,
    'boost_ends', case when boost_ends > now() and coin_boost > 1 then extract(epoch from boost_ends)::bigint end,
    'sale', case when sale_ends > now() then sale else 0 end,
    'sale_ends', case when sale_ends > now() and sale > 0 then extract(epoch from sale_ends)::bigint end,
    'newest_android', (select coalesce(max(build), 0) from public.letters
      where player is null and phone in ('', 'android') and now() between starts_at and ends_at),
    'newest_ios', (select coalesce(max(build), 0) from public.letters
      where player is null and phone in ('', 'ios') and now() between starts_at and ends_at),
    'prizes', prizes)
  from public.game_settings;
$$;

-- The app: letters not opened yet, the settings, and the player's name (it
-- may have been changed on the control page).
create or replace function public._is_for(l public.letters, p public.players) returns boolean
language sql stable security definer set search_path = public as $$
  select case
    when l.player is not null then l.player = p.id
    when l.grp = 'future' then true
    when l.grp = 'all' then p.created_at <= l.starts_at
    else exists (select 1 from public.letters_to t where t.letter = l.id and t.player = p.id) end;
$$;

create or replace function public.inbox(p_id uuid, p_secret text) returns json
language plpgsql stable security definer set search_path = public, extensions as $$
begin
  if not public._auth(p_id, p_secret) then return json_build_object('error', 'unknown'); end if;
  return json_build_object(
    'name', (select name from public.players where id = p_id),
    'settings', public._settings(),
    'letters', (
      select coalesce(json_agg(json_build_object(
          'id', l.id, 'title', l.title, 'body', l.body,
          'coins', l.coins, 'item', l.item, 'count', l.item_count, 'build', l.build, 'phone', l.phone,
          'sent', extract(epoch from l.starts_at)::bigint) order by l.id), '[]'::json)
        from public.letters l join public.players p on p.id = p_id
       where now() between l.starts_at and l.ends_at
         and public._is_for(l, p)
         and not exists (select 1 from public.letters_opened o where o.letter = l.id and o.player = p_id)));
end $$;

create or replace function public.open_letter(p_id uuid, p_secret text, p_letter bigint) returns json
language plpgsql security definer set search_path = public, extensions as $$
begin
  if not public._auth(p_id, p_secret) then return json_build_object('error', 'unknown'); end if;
  insert into public.letters_opened (letter, player)
  select l.id, p_id from public.letters l join public.players p on p.id = p_id
   where l.id = p_letter and l.starts_at <= now() and public._is_for(l, p)
  on conflict do nothing;
  return json_build_object('ok', true);
end $$;

-- Stops anyone who isn't an admin, who hasn't given the code from their phone
-- (aal2), or whose sign-in was ended. Every studio_ function starts with it.
create or replace function public._admin_only() returns void
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null
     or not exists (select 1 from public.admins where user_id = auth.uid())
     or coalesce(auth.jwt() ->> 'aal', '') <> 'aal2'
     or not exists (select 1 from auth.sessions s
                     where s.id::text = auth.jwt() ->> 'session_id' and s.user_id = auth.uid()) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
end $$;

create or replace function public._note(p_what text) returns void
language sql security definer set search_path = public as $$
  insert into public.studio_log (what) values (p_what);
$$;

-- Where the studio account is signed in, and what was done lately.
create or replace function public.studio_security() returns json
language plpgsql stable security definer set search_path = public as $$
begin
  perform public._admin_only();
  return json_build_object(
    'devices', (select coalesce(json_agg(json_build_object(
        'since', s.created_at, 'agent', coalesce(s.user_agent, ''), 'full', s.aal::text = 'aal2',
        'this', s.id::text = auth.jwt() ->> 'session_id') order by s.created_at desc), '[]'::json)
      from auth.sessions s where s.user_id = auth.uid()),
    'log', (select coalesce(json_agg(json_build_object('at', l.at, 'what', l.what) order by l.id desc), '[]'::json)
      from (select * from public.studio_log order by id desc limit 50) l));
end $$;

-- The players in a group right now: 'new' (joined this week), 'away' (not
-- played for a week) or 'top' (this week's first 10).
create or replace function public._group(p_group text) returns setof uuid
language sql stable security definer set search_path = public as $$
  select id from public.players where p_group = 'new' and created_at > now() - interval '7 days'
  union all
  select id from public.players where p_group = 'away' and updated_at < now() - interval '7 days'
  union all
  (select id from public.players where p_group = 'top' and not hidden and week = public._week_now() and week_points > 0
    order by week_points desc, updated_at limit 10);
$$;

create or replace function public.studio_overview() returns json
language plpgsql stable security definer set search_path = public as $$
begin
  perform public._admin_only();
  return json_build_object(
    'players', (select count(*) from public.players),
    'today', (select count(*) from public.players where updated_at > now() - interval '1 day'),
    'week', (select count(*) from public.players where updated_at > now() - interval '7 days'),
    'new_week', (select count(*) from public.players where created_at > now() - interval '7 days'),
    'hidden', (select count(*) from public.players where hidden and not blocked),
    'days', (select json_agg(json_build_object('day', d::date, 'new',
          (select count(*) from public.players p where (p.created_at at time zone 'utc')::date = d::date)) order by d)
        from generate_series((now() at time zone 'utc')::date - 13, (now() at time zone 'utc')::date, interval '1 day') d),
    'away', (select count(*) from public._group('away')),
    'top', (select count(*) from public._group('top')),
    'settings', (select row_to_json(g) from public.game_settings g));
end $$;

create or replace function public._player_row(p public.players) returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
    'id', p.id, 'name', p.name, 'levels', p.levels, 'stars', p.stars, 'best', p.best,
    'week_points', case when p.week = public._week_now() then p.week_points else 0 end,
    'medals', p.medal_points, 'hidden', p.hidden, 'blocked', p.blocked,
    'reports', (select count(*) from public.reports r where r.target = p.id),
    'joined', p.created_at, 'seen', p.updated_at);
$$;

-- p_show: 'all', 'reported' (or taken off the boards), 'new' (this week) or
-- 'away' (not played for a week). p_sort: 'seen', 'joined', 'stars', 'best'
-- or 'week'.
create or replace function public.studio_players(p_search text default '', p_show text default 'all', p_from int default 0, p_sort text default 'seen') returns json
language plpgsql stable security definer set search_path = public as $$
declare
  q text := lower(trim(coalesce(p_search, '')));
begin
  perform public._admin_only();
  return (
    with found as (
      select p from public.players p
       where (q = '' or position(q in p.name_key) > 0)
         and (p_show <> 'reported' or p.hidden or exists (select 1 from public.reports r where r.target = p.id))
         and (p_show <> 'new' or p.created_at > now() - interval '7 days')
         and (p_show <> 'away' or p.updated_at < now() - interval '7 days')
    )
    select json_build_object(
      'total', (select count(*) from found),
      'players', (select coalesce(json_agg(public._player_row(x.p)), '[]'::json)
                    from (select p from found order by
                            case p_sort when 'stars' then (p).stars when 'best' then (p).best
                              when 'week' then case when (p).week = public._week_now() then (p).week_points else 0 end
                              when 'joined' then extract(epoch from (p).created_at) else 0 end desc,
                            (p).updated_at desc, (p).id
                          limit 50 offset greatest(coalesce(p_from, 0), 0)) x)));
end $$;

-- p_do: 'hide', 'show', 'rename' (to p_name) or 'delete' (their
-- phone may sign up again; 'hide' keeps them off the boards).
create or replace function public.studio_player(p_player uuid, p_do text, p_name text default null) returns json
language plpgsql security definer set search_path = public, extensions as $$
declare
  problem text;
  who text;
begin
  perform public._admin_only();
  select name into who from public.players where id = p_player;
  if who is null then return json_build_object('error', 'no_player'); end if;
  if p_do = 'hide' then
    update public.players set hidden = true, blocked = true where id = p_player;
  elsif p_do = 'show' then
    update public.players set hidden = false, blocked = false where id = p_player;
    delete from public.reports where target = p_player;
  elsif p_do = 'rename' then
    problem := public._name_problem(p_name);
    if problem is not null then return json_build_object('error', problem); end if;
    if exists (select 1 from public.players where name_key = lower(p_name) and id <> p_player) then
      return json_build_object('error', 'taken');
    end if;
    update public.players set name = p_name, name_key = lower(p_name), hidden = blocked where id = p_player;
    delete from public.reports where target = p_player;
  elsif p_do = 'delete' then
    delete from public.players where id = p_player;
  else
    return json_build_object('error', 'unknown_action');
  end if;
  perform public._note(case p_do when 'hide' then 'Hid ' || who || ' from Ranks' when 'show' then 'Put ' || who || ' back on Ranks'
    when 'rename' then 'Renamed ' || who || ' to ' || p_name else 'Deleted ' || who end);
  return json_build_object('ok', true);
end $$;

create or replace function public.studio_send(
  p_player uuid, p_title text, p_body text default '', p_coins int default 0,
  p_item text default '', p_count int default 0, p_days int default 30,
  p_group text default 'all', p_start timestamptz default null, p_build int default 0, p_phone text default ''
) returns json
language plpgsql security definer set search_path = public as $$
declare
  title text := left(trim(coalesce(p_title, '')), 40);
  item text := coalesce(p_item, '');
  cnt int := least(greatest(coalesce(p_count, 0), 0), 20);
  starts timestamptz := greatest(coalesce(p_start, now()), now());
  grp text := coalesce(p_group, 'all');
  new_id bigint;
  many int;
begin
  perform public._admin_only();
  if title = '' then return json_build_object('error', 'no_title'); end if;
  if item not in ('', 'bomb', 'rainbow', 'freeze', 'drops', 'lightning', 'swap', 'fever') then
    return json_build_object('error', 'bad_item');
  end if;
  if grp not in ('all', 'future', 'new', 'away', 'top') then return json_build_object('error', 'bad_group'); end if;
  if coalesce(p_phone, '') not in ('', 'android', 'ios') or coalesce(p_build, 0) not between 0 and 100000 then
    return json_build_object('error', 'bad_build');
  end if;
  if starts > now() + interval '1 year' then return json_build_object('error', 'bad_start'); end if;
  if p_player is null and grp in ('new', 'away', 'top') and not exists (select 1 from public._group(grp)) then
    return json_build_object('error', 'nobody');
  end if;
  if item = '' or cnt = 0 then item := ''; cnt := 0; end if;
  if p_player is not null and not exists (select 1 from public.players where id = p_player) then
    return json_build_object('error', 'no_player');
  end if;
  insert into public.letters (player, title, body, coins, item, item_count, grp, build, phone, starts_at, ends_at)
  values (p_player, title, left(trim(coalesce(p_body, '')), 300), least(greatest(coalesce(p_coins, 0), 0), 10000),
          item, cnt, grp, coalesce(p_build, 0), coalesce(p_phone, ''), starts, starts + make_interval(days => least(greatest(coalesce(p_days, 30), 1), 90)))
  returning id into new_id;
  if p_player is null and grp in ('new', 'away', 'top') then
    insert into public.letters_to (letter, player) select new_id, g from public._group(grp) g;
  end if;
  perform public._note(case when starts > now() then 'Planned "' else 'Sent "' end || title || '" to ' ||
    coalesce((select name from public.players where id = p_player),
      case grp when 'new' then 'new players' when 'away' then 'players who stopped playing' when 'top' then 'this week''s top 10'
        when 'future' then 'everyone and new players' else 'everyone' end));
  return json_build_object('ok', true, 'id', new_id);
end $$;

create or replace function public.studio_letters() returns json
language plpgsql stable security definer set search_path = public as $$
begin
  perform public._admin_only();
  return (select coalesce(json_agg(json_build_object(
      'id', l.id, 'to', p.name, 'title', l.title, 'body', l.body, 'coins', l.coins,
      'item', l.item, 'count', l.item_count, 'sent', l.starts_at, 'ends', l.ends_at,
      'group', l.grp, 'build', l.build, 'phone', l.phone,
      'people', (select count(*) from public.letters_to t where t.letter = l.id),
      'opened', (select count(*) from public.letters_opened o where o.letter = l.id)) order by l.id desc), '[]'::json)
    from (select * from public.letters order by id desc limit 100) l
    left join public.players p on p.id = l.player);
end $$;

-- Takes a letter back from everyone who hasn't opened it yet.
create or replace function public.studio_unsend(p_letter bigint) returns json
language plpgsql security definer set search_path = public as $$
begin
  perform public._admin_only();
  perform public._note('Took back "' || title || '"') from public.letters where id = p_letter;
  delete from public.letters where id = p_letter;
  return json_build_object('ok', true);
end $$;

-- Each setting left null stays as it is. p_hours is how long a boost runs.
create or replace function public.studio_set(
  p_crew boolean default null, p_boost int default null, p_hours int default null, p_prizes int[] default null,
  p_sale int default null, p_sale_hours int default null
) returns json
language plpgsql security definer set search_path = public as $$
begin
  perform public._admin_only();
  if p_boost is not null and p_boost not between 1 and 3 then return json_build_object('error', 'bad_boost'); end if;
  if p_sale is not null and p_sale not between 0 and 75 then return json_build_object('error', 'bad_sale'); end if;
  if p_prizes is not null and (coalesce(array_length(p_prizes, 1), 0) <> 4 or exists (
      select 1 from unnest(p_prizes) v where v is null or v < 0 or v > 5000)) then
    return json_build_object('error', 'bad_prizes');
  end if;
  update public.game_settings set
    crew = coalesce(p_crew, crew),
    prizes = coalesce(p_prizes, prizes),
    coin_boost = coalesce(p_boost, coin_boost),
    sale = coalesce(p_sale, sale),
    sale_ends = case when p_sale is null then sale_ends when p_sale = 0 then null
                     else now() + make_interval(hours => least(greatest(coalesce(p_sale_hours, 24), 1), 168)) end,
    boost_ends = case when p_boost is null then boost_ends when p_boost = 1 then null
                      else now() + make_interval(hours => least(greatest(coalesce(p_hours, 24), 1), 168)) end;
  if p_crew is not null then perform public._note(case when p_crew then 'Turned bots on' else 'Turned bots off' end); end if;
  if p_prizes is not null then perform public._note('Set weekly prizes to ' || array_to_string(p_prizes, ', ')); end if;
  if p_boost is not null then perform public._note(case p_boost when 1 then 'Set coins back to normal' when 2 then 'Started double coins' else 'Started triple coins' end); end if;
  if p_sale is not null then perform public._note(case p_sale when 0 then 'Ended the shop sale' else 'Started a sale: ' || p_sale || '% off' end); end if;
  return (select row_to_json(g) from public.game_settings g);
end $$;

-- Words a name may not contain. p_add and p_remove may both be null: just read.
create or replace function public.studio_words(p_add text default null, p_remove text default null) returns json
language plpgsql security definer set search_path = public as $$
declare
  word text := lower(trim(coalesce(p_add, '')));
begin
  perform public._admin_only();
  if word <> '' then
    if char_length(word) not between 2 and 30 then return json_build_object('error', 'bad_word'); end if;
    insert into public.banned_words values (word) on conflict do nothing;
    perform public._note('Blocked the word "' || word || '"');
  end if;
  if p_remove is not null then
    delete from public.banned_words w where w.word = p_remove;
    perform public._note('Allowed the word "' || p_remove || '"');
  end if;
  return (select coalesce(json_agg(w.word order by w.word), '[]'::json) from public.banned_words w);
end $$;

revoke all on function public._settings, public._is_for, public._group, public._admin_only, public._note, public._player_row from public, anon, authenticated;
revoke all on function public.studio_overview, public.studio_players, public.studio_player, public.studio_send,
  public.studio_letters, public.studio_unsend, public.studio_set, public.studio_words, public.studio_security from public, anon;
grant execute on function public.studio_overview, public.studio_players, public.studio_player, public.studio_send,
  public.studio_letters, public.studio_unsend, public.studio_set, public.studio_words, public.studio_security to authenticated;
grant execute on function public.inbox, public.open_letter to anon;
