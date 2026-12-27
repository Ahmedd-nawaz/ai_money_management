-- Phase 9 combined apply script: migrations 09 + 10 in ONE paste.
-- Supabase Dashboard -> SQL Editor -> New query -> paste ALL of this -> Run.
-- Idempotent: safe to run more than once. See docs/PHASE_9_SETUP.md.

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

-- ===== migration 10: Udhar Khata =====

-- Phase 9, migration 10: Udhar Khata (loan ledger).
--
-- Per-person borrow/lend/repay hisaab: khata_people + khata_entries.
-- Each entry may link to the account transaction that moved the
-- money (category 'Udhar', excluded from income/spending reports).
-- Soft deletes (deleted_at) match the rest of sync; RLS is
-- owner-only like every other user table.
--
-- Idempotent: safe to run more than once. Apply in the Supabase
-- Dashboard SQL Editor (or `supabase db push`) — see
-- docs/PHASE_9_SETUP.md, which also contains migrations 09+10 as
-- one paste. Until applied, the app keeps khata (and planning)
-- data safely on the device and syncs it automatically afterwards.

create table if not exists public.khata_people (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users (id) on delete cascade,
  name       text not null check (length(trim(name)) > 0),
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, user_id)
);

create index if not exists khata_people_user_idx
  on public.khata_people (user_id);

drop trigger if exists khata_people_set_updated_at on public.khata_people;
create trigger khata_people_set_updated_at
  before update on public.khata_people
  for each row execute function public.set_updated_at();

create table if not exists public.khata_entries (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null references auth.users (id) on delete cascade,
  person_id      uuid not null,
  kind           text not null
                   check (kind in ('borrowed', 'lent',
                                   'repaid_given', 'repaid_received')),
  amount_minor   bigint not null check (amount_minor > 0),
  currency       char(3) not null default 'PKR'
                   check (currency ~ '^[A-Z]{3}$'),
  occurred_at    timestamptz not null default now(),
  note           text not null default '',
  account_id     uuid,
  transaction_id uuid,
  deleted_at     timestamptz,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  unique (id, user_id),
  -- Composite FKs: an entry can only reference the same user's
  -- person / account / transaction rows.
  foreign key (person_id, user_id)
    references public.khata_people (id, user_id) on delete restrict,
  foreign key (account_id, user_id)
    references public.accounts (id, user_id)
    on delete set null (account_id),
  foreign key (transaction_id, user_id)
    references public.transactions (id, user_id)
    on delete set null (transaction_id)
);

create index if not exists khata_entries_user_occurred_idx
  on public.khata_entries (user_id, occurred_at desc);
create index if not exists khata_entries_person_idx
  on public.khata_entries (person_id);
create index if not exists khata_entries_transaction_idx
  on public.khata_entries (transaction_id)
  where transaction_id is not null;

drop trigger if exists khata_entries_set_updated_at on public.khata_entries;
create trigger khata_entries_set_updated_at
  before update on public.khata_entries
  for each row execute function public.set_updated_at();

-- Row-level security: owner-only CRUD, same pattern as migration 06.
alter table public.khata_people enable row level security;
alter table public.khata_entries enable row level security;

grant select, insert, update, delete on public.khata_people to authenticated;
grant select, insert, update, delete on public.khata_entries to authenticated;

drop policy if exists "khata_people: select own" on public.khata_people;
create policy "khata_people: select own" on public.khata_people
  for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists "khata_people: insert own" on public.khata_people;
create policy "khata_people: insert own" on public.khata_people
  for insert to authenticated
  with check (user_id = (select auth.uid()));

drop policy if exists "khata_people: update own" on public.khata_people;
create policy "khata_people: update own" on public.khata_people
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists "khata_people: delete own" on public.khata_people;
create policy "khata_people: delete own" on public.khata_people
  for delete to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists "khata_entries: select own" on public.khata_entries;
create policy "khata_entries: select own" on public.khata_entries
  for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists "khata_entries: insert own" on public.khata_entries;
create policy "khata_entries: insert own" on public.khata_entries
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.khata_people p
      where p.id = person_id and p.user_id = (select auth.uid())
    )
  );

drop policy if exists "khata_entries: update own" on public.khata_entries;
create policy "khata_entries: update own" on public.khata_entries
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.khata_people p
      where p.id = person_id and p.user_id = (select auth.uid())
    )
  );

drop policy if exists "khata_entries: delete own" on public.khata_entries;
create policy "khata_entries: delete own" on public.khata_entries
  for delete to authenticated
  using (user_id = (select auth.uid()));
