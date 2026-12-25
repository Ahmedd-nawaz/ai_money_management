-- Phase 2, migration 01: shared trigger function, identity tables.
--
-- Conventions used across all migrations (see supabase/README.md):
--   * Money is bigint MINOR units (paisa/cents), matching the Flutter models
--     in lib/core/models.dart. Direction comes from the row type; amounts
--     that represent a magnitude are CHECKed > 0. Never float/numeric money.
--   * Currency is char(3) ISO code, default 'PKR' (app default).
--   * Enum-like fields are text + CHECK (not pg enums) so values can evolve
--     with a simple migration, matching the backend plan's check(...) style.
--   * Every user-owned row carries user_id -> auth.users(id) ON DELETE
--     CASCADE; that column is what Row Level Security checks (migration 06).
--   * created_at/updated_at are timestamptz; updated_at is maintained by
--     the public.set_updated_at() trigger attached to each table.
--
-- NOTE: references to auth.users / auth.uid() require a Supabase database
-- (hosted project or local Supabase stack); they do not exist in vanilla
-- PostgreSQL.

-- No extensions required: gen_random_uuid() is built into PostgreSQL 13+
-- (Supabase runs 15+), so pgcrypto is not needed.

-- Shared updated_at trigger function ---------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- profiles: 1:1 with auth.users --------------------------------------------
create table public.profiles (
  id                   uuid primary key references auth.users (id) on delete cascade,
  display_name         text,
  avatar_url           text,
  base_currency        char(3) not null default 'PKR'
                         check (base_currency ~ '^[A-Z]{3}$'),
  locale               text,
  timezone             text,
  onboarding_completed boolean not null default false,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- user_preferences: 1:1 with profiles ---------------------------------------
-- Columns mirror AppSettings in lib/core/models.dart (appearance,
-- notify flags, quiet hours, starting balance / safety buffer) plus the
-- plan's week_start and ai_consent. Notification prefs are explicit columns
-- rather than the plan's jsonb blob so they match the app model 1:1.
create table public.user_preferences (
  user_id                uuid primary key
                           references public.profiles (id) on delete cascade,
  theme                  text not null default 'system'
                           check (theme in ('system', 'light', 'dark')),
  week_start             smallint not null default 1
                           check (week_start between 0 and 6),  -- 0 = Sunday
  notify_bills           boolean not null default true,
  notify_budgets         boolean not null default true,
  notify_goals           boolean not null default false,
  quiet_hours            boolean not null default false,
  ai_consent             boolean not null default false,
  starting_balance_minor bigint not null default 0,
  buffer_minor           bigint not null default 0 check (buffer_minor >= 0),
  created_at             timestamptz not null default now(),
  updated_at             timestamptz not null default now()
);

create trigger user_preferences_set_updated_at
  before update on public.user_preferences
  for each row execute function public.set_updated_at();

-- Auto-create profile + preferences on sign-up ------------------------------
-- Runs as the function owner (security definer) because the new user has no
-- session yet; search_path is pinned to prevent hijacking. Guest/manual
-- mode in the app never touches this: it only fires for real auth users.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, nullif(new.raw_user_meta_data ->> 'display_name', ''))
  on conflict (id) do nothing;

  insert into public.user_preferences (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

-- Only the auth trigger should ever call this.
revoke all on function public.handle_new_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
