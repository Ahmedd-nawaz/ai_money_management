-- Phase 2, migration 03: planning tables.
-- budgets / goals (+ contributions) / recurring_transactions / bills.
-- Matches lib/core/models.dart Budget, SavingsGoal, Bill, and the plan's
-- recurring_rules (named recurring_transactions here).
--
-- Note: the plan has no budget category-allocation table; a budget row is
-- either overall (category_id NULL) or for one category. That matches the
-- app's Budget model, so no allocations table is created.

-- budgets --------------------------------------------------------------------
create table public.budgets (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users (id) on delete cascade,
  category_id  uuid references public.categories (id) on delete cascade,
  period       text not null default 'monthly'
                 check (period in ('monthly', 'pay_cycle')),
  amount_minor bigint not null check (amount_minor >= 0),
  currency     char(3) not null default 'PKR'
                 check (currency ~ '^[A-Z]{3}$'),
  rollover     boolean not null default false,
  starts_on    date not null default current_date,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

-- One budget per (user, category, period, start). Two partial indexes
-- because the overall budget has category_id NULL.
create unique index budgets_user_category_period_key
  on public.budgets (user_id, category_id, period, starts_on)
  where category_id is not null;
create unique index budgets_user_overall_period_key
  on public.budgets (user_id, period, starts_on)
  where category_id is null;
create index budgets_category_idx
  on public.budgets (category_id) where category_id is not null;

create trigger budgets_set_updated_at
  before update on public.budgets
  for each row execute function public.set_updated_at();

-- goals ----------------------------------------------------------------------
-- App: SavingsGoal (target/current/status/targetDate). current_minor is a
-- cached total; goal_contributions below is the audit trail behind it.
create table public.goals (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references auth.users (id) on delete cascade,
  name          text not null check (length(trim(name)) > 0),
  target_minor  bigint not null check (target_minor > 0),
  current_minor bigint not null default 0 check (current_minor >= 0),
  currency      char(3) not null default 'PKR'
                  check (currency ~ '^[A-Z]{3}$'),
  target_date   date,
  status        text not null default 'active'
                  check (status in ('active', 'paused', 'archived')),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  unique (id, user_id)
);

create index goals_user_status_idx on public.goals (user_id, status);

create trigger goals_set_updated_at
  before update on public.goals
  for each row execute function public.set_updated_at();

-- goal_contributions -----------------------------------------------------------
create table public.goal_contributions (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null references auth.users (id) on delete cascade,
  goal_id        uuid not null,
  transaction_id uuid,
  -- Signed: positive = saved toward goal, negative = withdrawn.
  amount_minor   bigint not null check (amount_minor <> 0),
  currency       char(3) not null default 'PKR'
                   check (currency ~ '^[A-Z]{3}$'),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  foreign key (goal_id, user_id)
    references public.goals (id, user_id) on delete cascade,
  foreign key (transaction_id, user_id)
    references public.transactions (id, user_id)
    on delete set null (transaction_id)
);

create index goal_contributions_goal_idx
  on public.goal_contributions (goal_id);
create index goal_contributions_user_idx
  on public.goal_contributions (user_id);
create index goal_contributions_transaction_idx
  on public.goal_contributions (transaction_id)
  where transaction_id is not null;

create trigger goal_contributions_set_updated_at
  before update on public.goal_contributions
  for each row execute function public.set_updated_at();

-- recurring_transactions -------------------------------------------------------
-- A rule that generates expected transactions/bills. auto_post/confirmed
-- default false: detected recurring items need user confirmation before
-- they affect balances (plan ch.2).
create table public.recurring_transactions (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users (id) on delete cascade,
  account_id   uuid not null,
  category_id  uuid references public.categories (id) on delete set null,
  name         text not null check (length(trim(name)) > 0),
  type         text not null check (type in ('income', 'expense')),
  amount_minor bigint not null check (amount_minor > 0),
  currency     char(3) not null default 'PKR'
                 check (currency ~ '^[A-Z]{3}$'),
  cadence      text not null default 'monthly'
                 check (cadence in ('weekly', 'monthly', 'yearly', 'custom')),
  next_due     date not null,
  ends_on      date,
  auto_post    boolean not null default false,
  confirmed    boolean not null default false,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  unique (id, user_id),
  foreign key (account_id, user_id)
    references public.accounts (id, user_id) on delete restrict,
  check (ends_on is null or ends_on >= next_due)
);

create index recurring_transactions_user_next_due_idx
  on public.recurring_transactions (user_id, next_due);
create index recurring_transactions_account_idx
  on public.recurring_transactions (account_id);
create index recurring_transactions_category_idx
  on public.recurring_transactions (category_id)
  where category_id is not null;

create trigger recurring_transactions_set_updated_at
  before update on public.recurring_transactions
  for each row execute function public.set_updated_at();

-- bills ------------------------------------------------------------------------
-- App: Bill (name/amount/dueDate/cadence/state/isIncome) with
-- BillState { confirmed, detected, paid }. The plan's lifecycle values
-- (upcoming/overdue/skipped) are also allowed so the backend can advance
-- bill state without a schema change.
create table public.bills (
  id                   uuid primary key default gen_random_uuid(),
  user_id              uuid not null references auth.users (id) on delete cascade,
  name                 text not null check (length(trim(name)) > 0),
  amount_minor         bigint not null check (amount_minor > 0),
  currency             char(3) not null default 'PKR'
                         check (currency ~ '^[A-Z]{3}$'),
  due_date             date not null,
  cadence              text not null default 'monthly'
                         check (cadence in ('weekly', 'monthly', 'yearly',
                                            'custom', 'once')),
  status               text not null default 'confirmed'
                         check (status in ('confirmed', 'detected', 'upcoming',
                                           'paid', 'overdue', 'skipped')),
  is_income            boolean not null default false,
  recurring_id         uuid,
  paid_transaction_id  uuid,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  -- Column-list SET NULL (PostgreSQL 15+, which Supabase runs): null only
  -- recurring_id, never the NOT NULL user_id.
  foreign key (paid_transaction_id, user_id)
    references public.transactions (id, user_id)
    on delete set null (paid_transaction_id),
  foreign key (recurring_id, user_id)
    references public.recurring_transactions (id, user_id)
    on delete set null (recurring_id)
);

create index bills_user_due_date_idx on public.bills (user_id, due_date);
create index bills_recurring_idx
  on public.bills (recurring_id) where recurring_id is not null;
create index bills_paid_transaction_idx
  on public.bills (paid_transaction_id) where paid_transaction_id is not null;

create trigger bills_set_updated_at
  before update on public.bills
  for each row execute function public.set_updated_at();
