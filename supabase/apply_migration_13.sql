-- Phase 13, migration 13: future khata commitments, committee/BC
-- tracker, zakat records, committee notification preference.
--
--   * khata_commitments -- scheduled pay/receive ("30 Dec ko Asim
--     ko 1000 dene hain"). No money moves and the khata balance
--     does not change until the user marks it paid in the app,
--     which creates the real khata entry + linked transaction.
--   * committees + committee_payments -- rotating savings (BC):
--     duration = members months, pot = members x instalment.
--     Instalment/pot transactions use category 'Committee'
--     (savings-like, excluded from income/spending reports).
--   * zakat_records -- saved zakat calculations (manual gold/
--     silver rates; nisab silver 612.36g / gold 87.48g, 2.5%).
--   * user_preferences.notify_committee -- committee reminders.
--
-- RLS owner-only + grants (authenticated CRUD, service_role
-- select/delete for delete-account) like migrations 10/11.
-- Idempotent: safe to run more than once. Apply in the Supabase
-- Dashboard SQL Editor (or `supabase db push`) — see
-- docs/PHASE_13_SETUP.md, which also contains this file as one
-- paste (supabase/apply_migration_13.sql). Until applied, the app
-- keeps this data safely on the device (sync section 'phase13'
-- pauses, core sync continues) and syncs it automatically after.

create table if not exists public.khata_commitments (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references auth.users (id) on delete cascade,
  person_id     uuid,
  direction     text not null check (direction in ('pay', 'receive')),
  amount_minor  bigint not null check (amount_minor > 0),
  currency      char(3) not null default 'PKR'
                  check (currency ~ '^[A-Z]{3}$'),
  due_at        timestamptz not null,
  status        text not null default 'pending'
                  check (status in ('pending', 'paid', 'cancelled')),
  note          text not null default '',
  paid_entry_id uuid,
  deleted_at    timestamptz,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  unique (id, user_id),
  foreign key (person_id, user_id)
    references public.khata_people (id, user_id)
    on delete set null (person_id)
);

create index if not exists khata_commitments_user_due_idx
  on public.khata_commitments (user_id, due_at);

drop trigger if exists khata_commitments_set_updated_at
  on public.khata_commitments;
create trigger khata_commitments_set_updated_at
  before update on public.khata_commitments
  for each row execute function public.set_updated_at();

create table if not exists public.committees (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null references auth.users (id) on delete cascade,
  name              text not null check (length(trim(name)) > 0),
  members           int not null check (members >= 2),
  installment_minor bigint not null check (installment_minor > 0),
  currency          char(3) not null default 'PKR'
                      check (currency ~ '^[A-Z]{3}$'),
  start_date        date not null,
  payment_day       int not null default 1 check (payment_day between 1 and 31),
  my_turn           int not null default 1 check (my_turn >= 1),
  organizer         text not null default '',
  deleted_at        timestamptz,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  unique (id, user_id)
);

create index if not exists committees_user_idx
  on public.committees (user_id);

drop trigger if exists committees_set_updated_at on public.committees;
create trigger committees_set_updated_at
  before update on public.committees
  for each row execute function public.set_updated_at();

create table if not exists public.committee_payments (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null references auth.users (id) on delete cascade,
  committee_id   uuid,
  month_index    int not null check (month_index >= 1),
  kind           text not null check (kind in ('instalment', 'pot')),
  amount_minor   bigint not null check (amount_minor > 0),
  currency       char(3) not null default 'PKR'
                   check (currency ~ '^[A-Z]{3}$'),
  paid_at        timestamptz not null default now(),
  account_id     uuid,
  transaction_id uuid,
  note           text not null default '',
  deleted_at     timestamptz,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  unique (id, user_id),
  foreign key (committee_id, user_id)
    references public.committees (id, user_id)
    on delete set null (committee_id),
  foreign key (account_id, user_id)
    references public.accounts (id, user_id)
    on delete set null (account_id),
  foreign key (transaction_id, user_id)
    references public.transactions (id, user_id)
    on delete set null (transaction_id)
);

create index if not exists committee_payments_user_idx
  on public.committee_payments (user_id, committee_id);

drop trigger if exists committee_payments_set_updated_at
  on public.committee_payments;
create trigger committee_payments_set_updated_at
  before update on public.committee_payments
  for each row execute function public.set_updated_at();

create table if not exists public.zakat_records (
  id                         uuid primary key default gen_random_uuid(),
  user_id                    uuid not null references auth.users (id) on delete cascade,
  currency                   char(3) not null default 'PKR'
                               check (currency ~ '^[A-Z]{3}$'),
  cash_minor                 bigint not null default 0,
  bank_minor                 bigint not null default 0,
  gold_grams                 numeric not null default 0,
  gold_rate_minor_per_gram   bigint not null default 0,
  silver_grams               numeric not null default 0,
  silver_rate_minor_per_gram bigint not null default 0,
  inventory_minor            bigint not null default 0,
  receivables_minor          bigint not null default 0,
  investments_minor          bigint not null default 0,
  debts_minor                bigint not null default 0,
  basis                      text not null default 'silver'
                               check (basis in ('silver', 'gold')),
  net_minor                  bigint not null default 0,
  nisab_minor                bigint not null default 0,
  zakat_minor                bigint not null default 0,
  anniversary                date,
  calculated_at              timestamptz not null default now(),
  deleted_at                 timestamptz,
  created_at                 timestamptz not null default now(),
  updated_at                 timestamptz not null default now(),
  unique (id, user_id)
);

create index if not exists zakat_records_user_idx
  on public.zakat_records (user_id, calculated_at desc);

drop trigger if exists zakat_records_set_updated_at
  on public.zakat_records;
create trigger zakat_records_set_updated_at
  before update on public.zakat_records
  for each row execute function public.set_updated_at();

alter table public.user_preferences
  add column if not exists notify_committee boolean not null default true;

-- Row-level security: owner-only CRUD, same pattern as migration 10.
alter table public.khata_commitments enable row level security;
alter table public.committees enable row level security;
alter table public.committee_payments enable row level security;
alter table public.zakat_records enable row level security;

grant select, insert, update, delete on public.khata_commitments to authenticated;
grant select, insert, update, delete on public.committees to authenticated;
grant select, insert, update, delete on public.committee_payments to authenticated;
grant select, insert, update, delete on public.zakat_records to authenticated;
grant select, delete on public.khata_commitments to service_role;
grant select, delete on public.committees to service_role;
grant select, delete on public.committee_payments to service_role;
grant select, delete on public.zakat_records to service_role;

do $$
declare
  t text;
begin
  foreach t in array array[
    'khata_commitments', 'committees', 'committee_payments', 'zakat_records'
  ] loop
    execute format('drop policy if exists "%s: select own" on public.%I', t, t);
    execute format(
      'create policy "%s: select own" on public.%I for select to authenticated using (user_id = (select auth.uid()))',
      t, t);
    execute format('drop policy if exists "%s: insert own" on public.%I', t, t);
    execute format(
      'create policy "%s: insert own" on public.%I for insert to authenticated with check (user_id = (select auth.uid()))',
      t, t);
    execute format('drop policy if exists "%s: update own" on public.%I', t, t);
    execute format(
      'create policy "%s: update own" on public.%I for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))',
      t, t);
    execute format('drop policy if exists "%s: delete own" on public.%I', t, t);
    execute format(
      'create policy "%s: delete own" on public.%I for delete to authenticated using (user_id = (select auth.uid()))',
      t, t);
  end loop;
end $$;
