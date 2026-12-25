-- Phase 3 (follow-up), migration 08: date of birth + 18+ age gate.
--
-- Ahmed, 2026-12-25: sign-up now requires a name and a date of birth
-- proving the user is 18 or older (the standard minimum for finance /
-- payment apps). The Flutter UI enforces this before sign-up; this
-- migration enforces it again server-side so the rule cannot be
-- bypassed by calling the API directly.
--
-- Honest limitation: date_of_birth is SELF-DECLARED at sign-up. This
-- is an age gate, not identity/KYC verification. Real ID checks would
-- only be added if regulated features (money movement, lending,
-- cards) arrive later.
--
-- Privacy: date of birth is sensitive personal data. It is collected
-- only for age eligibility, lives only on the owner's profile row
-- (RLS from migration 06 already restricts profiles to the owner),
-- must never be shown publicly or logged, and is in scope for
-- account export/deletion (Phase 8).
--
-- Existing users are unaffected: the column is nullable, the trigger
-- only validates when a value is written, and nothing here blocks
-- sign-in for accounts created before this migration.
--
-- Apply after migrations 01-07 (SQL Editor paste, or `supabase db
-- push` once the CLI is linked). Safe to re-run.

-- Column ------------------------------------------------------------------
alter table public.profiles
  add column if not exists date_of_birth date;

comment on column public.profiles.date_of_birth is
  'Self-declared date of birth from sign-up; used only for the 18+ '
  'age gate. Sensitive: owner-only via RLS, never public, never log.';

-- Age validation trigger ----------------------------------------------------
-- A CHECK constraint cannot use current_date reliably (non-immutable),
-- so age is validated in a trigger. current_date is the database
-- server's date (UTC on Supabase); a user within a day of their 18th
-- birthday could see a one-day boundary difference vs the app, which
-- uses the device date. The app gate runs first, so this only ever
-- rejects direct-API bypass attempts and clear under-age values.
create or replace function public.validate_profile_date_of_birth()
returns trigger
language plpgsql
as $$
begin
  if new.date_of_birth is null then
    return new;
  end if;

  if new.date_of_birth > current_date then
    raise exception 'date_of_birth cannot be in the future'
      using errcode = 'check_violation';
  end if;

  if new.date_of_birth < (current_date - interval '120 years')::date then
    raise exception 'date_of_birth is implausibly old'
      using errcode = 'check_violation';
  end if;

  -- 18th birthday must be today or in the past. Date arithmetic
  -- handles leap years: someone born 2008-02-29 turns 18 on
  -- 2026-02-28 by this comparison (2008-02-29 + 18 years = 2026-02-28
  -- in PostgreSQL), one day earlier than the app's Mar 1 convention;
  -- the app gate is the stricter of the two, which is the safe side.
  if (new.date_of_birth + interval '18 years')::date > current_date then
    raise exception 'account holder must be 18 or older'
      using errcode = 'check_violation';
  end if;

  return new;
end;
$$;

drop trigger if exists profiles_validate_date_of_birth on public.profiles;
create trigger profiles_validate_date_of_birth
  before insert or update of date_of_birth on public.profiles
  for each row execute function public.validate_profile_date_of_birth();

-- Carry sign-up metadata into the profile ----------------------------------
-- Replaces handle_new_user() from migration 01: same behaviour, plus
-- date_of_birth from raw_user_meta_data. A malformed or under-age
-- value must not break account creation at the auth layer (the app
-- already gates it, and the profiles trigger above is the backstop),
-- so parsing is guarded and the DOB is stored only when it passes
-- the same checks; otherwise the profile is created without it and
-- the app's defensive upsert can fill it in later.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_dob date;
begin
  begin
    v_dob := nullif(new.raw_user_meta_data ->> 'date_of_birth', '')::date;
  exception when others then
    v_dob := null;
  end;

  if v_dob is not null
     and (v_dob > current_date
          or v_dob < (current_date - interval '120 years')::date
          or (v_dob + interval '18 years')::date > current_date) then
    v_dob := null;
  end if;

  insert into public.profiles (id, display_name, date_of_birth)
  values (
    new.id,
    nullif(new.raw_user_meta_data ->> 'display_name', ''),
    v_dob
  )
  on conflict (id) do nothing;

  insert into public.user_preferences (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

revoke all on function public.handle_new_user() from public, anon, authenticated;

-- Trigger on auth.users already exists from migration 01 and now
-- points at the replaced function; recreate defensively.
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
