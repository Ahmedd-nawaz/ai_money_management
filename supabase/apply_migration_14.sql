-- Phase 14, migration 14: UI language preference + khata
-- commitment snooze ("abhi nahi" on the due-date confirm).
--
--   * user_preferences.language -- 'en' | 'roman' | 'ur'
--     (English / Roman Urdu / Urdu script), user-changeable in
--     Profile, synced like appearance.
--   * khata_commitments.snoozed_until -- when the due date
--     arrives the app asks "de diye ya nahi?"; "abhi nahi"
--     snoozes the confirm/reminder until this date. Mark paid
--     still ends the commitment (status='paid').
--
-- Idempotent: safe to run more than once. Apply in the Supabase
-- Dashboard SQL Editor — see docs/PHASE_14_SETUP.md (one paste:
-- supabase/apply_migration_14.sql). Until applied, the app keeps
-- language/snooze on the device: upserts carrying these columns
-- retry once without them, so core sync never breaks.

alter table public.user_preferences
  add column if not exists language text not null default 'en'
  check (language in ('en', 'roman', 'ur'));

alter table public.khata_commitments
  add column if not exists snoozed_until timestamptz;
