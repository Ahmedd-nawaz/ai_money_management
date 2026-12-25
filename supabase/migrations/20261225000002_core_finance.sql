-- Phase 2, migration 02: core finance tables.
-- accounts / categories / transactions, matching lib/core/models.dart:
--   AccountType { checking, savings, creditCard, cash } -> snake_case below
--     ('wallet'/'other' from the backend plan are allowed for future use).
--   TxType { income, expense, transfer, refund }, TxStatus { posted, pending }.
--   One transactions table for all types (plan ch.2): transfers/refunds must
--   not double-count in balance math.
--
-- Cross-user reference integrity: accounts has unique (id, user_id) so
-- transactions can use composite FKs (account_id, user_id) -> accounts.
-- RLS alone cannot stop a user referencing another user's account UUID;
-- the composite FK makes that structurally impossible. Categories cannot
-- use this trick (system rows have user_id NULL), so category ownership is
-- enforced in the RLS policies instead (migration 06).

-- accounts -------------------------------------------------------------------
create table public.accounts (
  id                    uuid primary key default gen_random_uuid(),
  user_id               uuid not null references auth.users (id) on delete cascade,
  name                  text not null check (length(trim(name)) > 0),
  type                  text not null default 'cash'
                          check (type in ('checking', 'savings', 'credit_card',
                                          'cash', 'wallet', 'other')),
  currency              char(3) not null default 'PKR'
                          check (currency ~ '^[A-Z]{3}$'),
  -- May be negative (e.g. credit-card balance owed at setup).
  opening_balance_minor bigint not null default 0,
  included_in_overview  boolean not null default true,
  archived_at           timestamptz,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  unique (id, user_id)
);

create index accounts_user_id_idx on public.accounts (user_id);
create index accounts_user_archived_idx
  on public.accounts (user_id, archived_at);

create trigger accounts_set_updated_at
  before update on public.accounts
  for each row execute function public.set_updated_at();

-- categories -----------------------------------------------------------------
-- user_id NULL = system default category (seeded in migration 07, read-only
-- for users). Non-null = that user's custom category. This is the plan's
-- design; RLS (migration 06) allows selecting system + own rows and only
-- writing own rows.
create table public.categories (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid references auth.users (id) on delete cascade,
  name       text not null check (length(trim(name)) > 0),
  kind       text not null check (kind in ('income', 'expense', 'transfer')),
  icon       text,
  color      text,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- unique(user_id, name, kind) would not dedupe system rows (NULLs compare
-- distinct), so use two partial unique indexes instead.
create unique index categories_system_name_kind_key
  on public.categories (name, kind) where user_id is null;
create unique index categories_user_name_kind_key
  on public.categories (user_id, name, kind) where user_id is not null;
create index categories_user_id_idx on public.categories (user_id);

create trigger categories_set_updated_at
  before update on public.categories
  for each row execute function public.set_updated_at();

-- transactions ---------------------------------------------------------------
-- amount_minor is always positive; direction comes from type (app model).
-- A transfer is a single row (app model): account_id = source,
-- to_account_id = destination. transfer_pair_id is reserved for a future
-- paired-row sync/bank-import model and is normally NULL.
-- deleted_at = soft delete so undo/audit works (plan ch.2); app queries
-- must filter deleted_at is null.
create table public.transactions (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references auth.users (id) on delete cascade,
  account_id       uuid not null,
  to_account_id    uuid,
  category_id      uuid references public.categories (id) on delete set null,
  type             text not null
                     check (type in ('income', 'expense', 'transfer', 'refund')),
  status           text not null default 'posted'
                     check (status in ('posted', 'pending')),
  name             text not null check (length(trim(name)) > 0),  -- merchant / description
  amount_minor     bigint not null check (amount_minor > 0),
  currency         char(3) not null default 'PKR'
                     check (currency ~ '^[A-Z]{3}$'),
  occurred_at      timestamptz not null default now(),
  note             text not null default '',
  tags             text[] not null default '{}',
  source           text not null default 'manual'
                     check (source in ('manual', 'bank_sync', 'ai_quick_add',
                                       'recurring', 'import')),
  transfer_pair_id uuid,
  refund_of_id     uuid,
  deleted_at       timestamptz,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  unique (id, user_id),
  foreign key (account_id, user_id)
    references public.accounts (id, user_id) on delete restrict,
  foreign key (to_account_id, user_id)
    references public.accounts (id, user_id) on delete restrict,
  -- Composite self-FK: a refund can only point at the same user's row.
  -- Column-list SET NULL (PostgreSQL 15+) nulls only refund_of_id.
  foreign key (refund_of_id, user_id)
    references public.transactions (id, user_id)
    on delete set null (refund_of_id),
  -- Transfers need a distinct destination; other types must not have one.
  check ((type = 'transfer' and to_account_id is not null
            and to_account_id <> account_id)
         or (type <> 'transfer' and to_account_id is null)),
  -- Only refunds point at an original transaction.
  check (type = 'refund' or refund_of_id is null)
);

create index transactions_user_occurred_idx
  on public.transactions (user_id, occurred_at desc);
create index transactions_user_category_idx
  on public.transactions (user_id, category_id);
create index transactions_account_idx
  on public.transactions (account_id);
create index transactions_to_account_idx
  on public.transactions (to_account_id) where to_account_id is not null;
create index transactions_category_idx
  on public.transactions (category_id) where category_id is not null;

create trigger transactions_set_updated_at
  before update on public.transactions
  for each row execute function public.set_updated_at();
