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
  update public.players set name = p_name, name_key = lower(p_name), hidden = false, updated_at = now() where id = p_id;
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
-- (unhide in the Table Editor: players.hidden = false).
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
