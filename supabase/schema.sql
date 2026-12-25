-- BioForge — Supabase schema (free subdomain launch)
-- Paste this whole file into Supabase Dashboard > SQL Editor > Run.
-- Safe to re-run: uses IF NOT EXISTS / ON CONFLICT DO NOTHING where possible.
-- Original code, MIT. No third-party branding/assets.

-- ============================================================
-- 1. Extensions
-- ============================================================
create extension if not exists pgcrypto;

-- ============================================================
-- 2. Reserved usernames (nobody can claim these)
-- ============================================================
create table if not exists public.reserved_usernames (
  username text primary key check (username = lower(username)),
  reason   text not null default 'reserved'
);

insert into public.reserved_usernames (username, reason) values
  ('admin','staff'), ('administrator','staff'), ('support','staff'),
  ('help','staff'), ('official','staff'), ('bioforge','brand'),
  ('bioforgeapp','brand'), ('getbioforge','brand'), ('staff','staff'),
  ('team','staff'), ('moderator','staff'), ('mod','staff'),
  ('security','staff'), ('abuse','staff'), ('report','staff'),
  ('login','route'), ('signup','route'), ('register','route'),
  ('logout','route'), ('dashboard','route'), ('settings','route'),
  ('account','route'), ('profile','route'), ('profiles','route'),
  ('explore','route'), ('leaderboard','route'), ('search','route'),
  ('api','route'), ('auth','route'), ('callback','route'),
  ('verify','route'), ('reset','route'), ('recover','route'),
  ('home','route'), ('about','route'), ('pricing','route'),
  ('terms','route'), ('privacy','route'), ('legal','route'),
  ('blog','route'), ('news','route'), ('app','route'),
  ('www','route'), ('mail','route'), ('email','route'),
  ('root','system'), ('system','system'), ('null','system'),
  ('undefined','system'), ('anonymous','system'), ('guest','system'),
  ('user','system'), ('users','system'), ('test','system'),
  ('demo','system'), ('example','system'), ('verified','badge'),
  ('premium','badge'), ('pro','badge'), ('creator','badge')
on conflict (username) do nothing;

-- ============================================================
-- 3. Profiles — one row per user, username is globally unique
-- ============================================================
create table if not exists public.profiles (
  id           uuid primary key references auth.users(id) on delete cascade,
  -- lower-case only, 3-24 chars, letters/numbers/underscore/dot, no leading/trailing dot
  username     text not null unique
               check (username ~ '^[a-z0-9][a-z0-9_.]{1,22}[a-z0-9]$'),
  display_name text not null default '',
  bio          text not null default '' check (char_length(bio) <= 300),
  avatar_url   text,
  banner_url   text,
  -- whole profile design (theme, effects, music, links, socials, widgets…)
  -- stored as JSON so the existing BioForge editor config maps 1:1
  config       jsonb not null default '{}'::jsonb,
  is_public    boolean not null default true,
  view_count   bigint not null default 0,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create index if not exists profiles_username_idx on public.profiles (username);

-- Block reserved names + keep username immutable after claim
create or replace function public.guard_username()
returns trigger language plpgsql as $$
begin
  new.username := lower(new.username);
  if exists (select 1 from public.reserved_usernames r where r.username = new.username) then
    raise exception 'username_reserved' using errcode = '23514';
  end if;
  if tg_op = 'UPDATE' and new.username is distinct from old.username then
    raise exception 'username_immutable' using errcode = '23514';
  end if;
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists profiles_guard_username on public.profiles;
create trigger profiles_guard_username
  before insert or update on public.profiles
  for each row execute function public.guard_username();

-- Username availability check for the claim UI (anon-safe, returns only a boolean)
create or replace function public.username_available(candidate text)
returns boolean language sql stable security definer set search_path = public as $$
  select candidate ~ '^[a-z0-9][a-z0-9_.]{1,22}[a-z0-9]$'
     and not exists (select 1 from public.reserved_usernames where username = lower(candidate))
     and not exists (select 1 from public.profiles where username = lower(candidate));
$$;
grant execute on function public.username_available(text) to anon, authenticated;

-- ============================================================
-- 4. Aliases (extra usernames redirecting to a profile)
-- ============================================================
create table if not exists public.aliases (
  alias      text primary key check (alias ~ '^[a-z0-9][a-z0-9_.]{1,22}[a-z0-9]$'),
  profile_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);
-- An alias can never shadow a real username or a reserved name:
create or replace function public.guard_alias()
returns trigger language plpgsql as $$
begin
  new.alias := lower(new.alias);
  if exists (select 1 from public.reserved_usernames where username = new.alias)
     or exists (select 1 from public.profiles where username = new.alias) then
    raise exception 'alias_unavailable' using errcode = '23514';
  end if;
  return new;
end $$;
drop trigger if exists aliases_guard on public.aliases;
create trigger aliases_guard before insert or update on public.aliases
  for each row execute function public.guard_alias();

-- ============================================================
-- 5. Analytics events (views + link clicks) — append-only
-- ============================================================
create table if not exists public.events (
  id         bigint generated always as identity primary key,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  kind       text not null check (kind in ('view','click')),
  link_id    text,                       -- which link was clicked (click only)
  referrer   text check (char_length(coalesce(referrer,'')) <= 500),
  country    text check (char_length(coalesce(country,'')) <= 2),
  created_at timestamptz not null default now()
);
create index if not exists events_profile_time_idx
  on public.events (profile_id, created_at desc);

-- Atomic view counter (called by the public profile page)
create or replace function public.bump_view(p_username text)
returns void language sql security definer set search_path = public as $$
  update public.profiles set view_count = view_count + 1
   where username = lower(p_username) and is_public;
$$;
grant execute on function public.bump_view(text) to anon, authenticated;

-- ============================================================
-- 6. Reports / moderation
-- ============================================================
create table if not exists public.reports (
  id                bigint generated always as identity primary key,
  reported_username text not null,
  reporter_email    text,
  reason            text not null check (char_length(reason) between 3 and 1000),
  status            text not null default 'open'
                    check (status in ('open','reviewed','actioned','dismissed')),
  created_at        timestamptz not null default now()
);

-- ============================================================
-- 7. Row Level Security
-- ============================================================
alter table public.profiles          enable row level security;
alter table public.aliases           enable row level security;
alter table public.events            enable row level security;
alter table public.reports           enable row level security;
alter table public.reserved_usernames enable row level security;

-- Profiles: anyone can read public profiles; only the owner writes theirs.
drop policy if exists profiles_public_read on public.profiles;
create policy profiles_public_read on public.profiles
  for select using (is_public or auth.uid() = id);
drop policy if exists profiles_owner_insert on public.profiles;
create policy profiles_owner_insert on public.profiles
  for insert with check (auth.uid() = id);
drop policy if exists profiles_owner_update on public.profiles;
create policy profiles_owner_update on public.profiles
  for update using (auth.uid() = id) with check (auth.uid() = id);
drop policy if exists profiles_owner_delete on public.profiles;
create policy profiles_owner_delete on public.profiles
  for delete using (auth.uid() = id);

-- Aliases: public read (redirect lookup), owner manages own.
drop policy if exists aliases_public_read on public.aliases;
create policy aliases_public_read on public.aliases for select using (true);
drop policy if exists aliases_owner_write on public.aliases;
create policy aliases_owner_write on public.aliases
  for all using (auth.uid() = profile_id) with check (auth.uid() = profile_id);

-- Events: anyone may record a view/click; only the profile owner reads stats.
drop policy if exists events_insert on public.events;
create policy events_insert on public.events for insert with check (true);
drop policy if exists events_owner_read on public.events;
create policy events_owner_read on public.events
  for select using (auth.uid() = profile_id);

-- Reports: anyone may file; nobody reads via API (Sohaib reads in dashboard /
-- service-role only, so reports stay private).
drop policy if exists reports_insert on public.reports;
create policy reports_insert on public.reports for insert with check (true);

-- Reserved list: readable so the UI can explain "reserved", never writable via API.
drop policy if exists reserved_read on public.reserved_usernames;
create policy reserved_read on public.reserved_usernames for select using (true);

-- ============================================================
-- 8. Storage buckets + upload limits
--    Free tier: 1 GB total storage, 50 MB/file hard cap.
--    We set much tighter per-file limits so GIF/video backgrounds
--    don't eat the whole quota in a few users.
-- ============================================================
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('avatars',     'avatars',     true,  2097152,  array['image/png','image/jpeg','image/webp','image/gif']),               -- 2 MB
  ('backgrounds', 'backgrounds', true,  10485760, array['image/png','image/jpeg','image/webp','image/gif','video/mp4','video/webm']), -- 10 MB
  ('music',       'music',       true,  8388608,  array['audio/mpeg','audio/ogg','audio/wav']),                             -- 8 MB
  ('host',        'host',        true,  10485760, array['image/png','image/jpeg','image/webp','image/gif','video/mp4','video/webm'])  -- 10 MB image/video host
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- Storage policies: public read; each user writes only inside their own
-- folder "<bucket>/<auth.uid()>/...". Run once; if a policy already exists
-- with the same name, drop it first in Dashboard > Storage > Policies.
do $$
declare b text;
begin
  foreach b in array array['avatars','backgrounds','music','host'] loop
    execute format('drop policy if exists "%s_public_read" on storage.objects', b);
    execute format('create policy "%s_public_read" on storage.objects for select using (bucket_id = %L)', b, b);
    execute format('drop policy if exists "%s_owner_insert" on storage.objects', b);
    execute format('create policy "%s_owner_insert" on storage.objects for insert with check (bucket_id = %L and auth.uid()::text = (storage.foldername(name))[1])', b, b);
    execute format('drop policy if exists "%s_owner_update" on storage.objects', b);
    execute format('create policy "%s_owner_update" on storage.objects for update using (bucket_id = %L and auth.uid()::text = (storage.foldername(name))[1])', b, b);
    execute format('drop policy if exists "%s_owner_delete" on storage.objects', b);
    execute format('create policy "%s_owner_delete" on storage.objects for delete using (bucket_id = %L and auth.uid()::text = (storage.foldername(name))[1])', b, b);
  end loop;
end $$;

-- ============================================================
-- Done. Next: Auth settings + email — see AUTH-EMAIL.md
-- ============================================================
