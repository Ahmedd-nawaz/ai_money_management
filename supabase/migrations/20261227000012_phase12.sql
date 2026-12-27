-- Phase 12, migration 12: account presets, khata due dates,
-- khata notification preference.
--
--   * accounts.preset            -- manual preset key ('cash',
--     'easypaisa', 'jazzcash', 'hbl', 'meezan', ...). Label/color
--     only; balances are typed by the user, nothing connects to a
--     bank/wallet. No CHECK constraint: the preset list lives in
--     the app and evolves without a migration.
--   * khata_entries.due_at       -- repayment due date ("30 Dec ko
--     Ahmed k 1000 dene hain"); drives the khata list highlight
--     and the local reminder notification.
--   * user_preferences.notify_khata -- khata reminder toggle,
--     mirroring notify_bills/notify_budgets/notify_goals.
--
-- Idempotent: safe to run more than once. Apply in the Supabase
-- Dashboard SQL Editor (or `supabase db push`).
--
-- Until applied, the app keeps working: the sync layer retries
-- account/khata/preference upserts without these three columns on
-- a missing-column error (42703/PGRST204), so core sync never
-- breaks. Preset/due-date/notify-khata values stay on the device
-- and sync on the next edit after this migration lands. Fetches
-- use select *, so older databases simply return rows without the
-- new keys.
--
-- No new grants or policies needed: grants are table-level
-- (authenticated CRUD from migrations 06/10, service_role
-- select/delete for delete-account from migration 11) and already
-- cover new columns; RLS policies are row-level and unchanged.

alter table public.accounts
  add column if not exists preset text;

alter table public.khata_entries
  add column if not exists due_at timestamptz;

alter table public.user_preferences
  add column if not exists notify_khata boolean not null default true;

-- Due-date lookups (overdue khata) only ever scan rows that have one.
create index if not exists khata_entries_due_at_idx
  on public.khata_entries (user_id, due_at)
  where due_at is not null;
