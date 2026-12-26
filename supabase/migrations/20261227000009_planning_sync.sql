-- Phase 6B, migration 09: planning sync (budgets / goals / bills).
--
-- The planning tables from migration 03 have no soft-delete column,
-- so a delete on one device could not propagate (or be undone)
-- through sync. Add deleted_at to match transactions. Also allow
-- the 'quarterly' bill cadence the app's Plan screen offers
-- (migration 03 only allowed weekly/monthly/yearly/custom/once).
--
-- Idempotent: safe to run more than once. Apply in the Supabase
-- Dashboard SQL Editor (or `supabase db push`) before testing
-- Phase 6B sync. No data is changed; existing rows get
-- deleted_at = NULL (alive).

alter table public.budgets
  add column if not exists deleted_at timestamptz;
alter table public.goals
  add column if not exists deleted_at timestamptz;
alter table public.bills
  add column if not exists deleted_at timestamptz;

-- Replace the bills cadence check with one that includes
-- 'quarterly'. The constraint name is the PostgreSQL default from
-- migration 03; drop-if-exists keeps this re-runnable.
alter table public.bills
  drop constraint if exists bills_cadence_check;
alter table public.bills
  add constraint bills_cadence_check
  check (cadence in ('weekly', 'monthly', 'quarterly', 'yearly',
                     'custom', 'once'));
