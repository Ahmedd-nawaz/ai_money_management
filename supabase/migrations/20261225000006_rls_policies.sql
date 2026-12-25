-- Phase 2, migration 06: Row Level Security + grants (plan ch.2.5).
--
-- Model:
--   * RLS enabled on EVERY table. Policies decide which rows; grants decide
--     which operations. Both are set deliberately here: default grants are
--     revoked first, then only the needed operations are granted.
--   * Owner tables: authenticated users get select/insert/update/delete on
--     rows where user_id = auth.uid() only. (select auth.uid()) form is
--     used so Postgres evaluates it once per query (Supabase guidance).
--   * Reference data (system categories, subscription_plans): public
--     select (anon + authenticated), no user writes.
--   * Backend-written tables (user_entitlements, subscription_events,
--     audit_logs, reports, ai_insights, notifications): users cannot
--     insert; the service role (Edge Functions) writes and bypasses RLS.
--     The service-role/secret key must NEVER ship in the Flutter app or git.
--   * Category references: because system categories have user_id NULL, a
--     composite FK cannot guard category_id. Insert/update policies on
--     transactions/budgets/recurring_transactions therefore also check the
--     category is a system category or the caller's own.

-- Enable RLS everywhere --------------------------------------------------------
alter table public.profiles               enable row level security;
alter table public.user_preferences       enable row level security;
alter table public.accounts               enable row level security;
alter table public.categories             enable row level security;
alter table public.transactions           enable row level security;
alter table public.budgets                enable row level security;
alter table public.goals                  enable row level security;
alter table public.goal_contributions     enable row level security;
alter table public.recurring_transactions enable row level security;
alter table public.bills                  enable row level security;
alter table public.reports                enable row level security;
alter table public.ai_insights            enable row level security;
alter table public.ai_chat_messages       enable row level security;
alter table public.notifications          enable row level security;
alter table public.user_devices           enable row level security;
alter table public.audit_logs             enable row level security;
alter table public.subscription_plans     enable row level security;
alter table public.user_entitlements      enable row level security;
alter table public.subscription_events    enable row level security;

-- Reset grants, then grant deliberately -----------------------------------------
revoke all on all tables in schema public from anon, authenticated;

-- profiles: own row, keyed by id = auth.uid(). No delete policy: account
-- deletion is a backend flow (plan ch.3/10), not a client delete.
grant select, insert, update on public.profiles to authenticated;

create policy "profiles: select own" on public.profiles
  for select to authenticated
  using ((select auth.uid()) = id);
create policy "profiles: insert own" on public.profiles
  for insert to authenticated
  with check ((select auth.uid()) = id);
create policy "profiles: update own" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- user_preferences: own row only, no client delete.
grant select, insert, update on public.user_preferences to authenticated;

create policy "user_preferences: select own" on public.user_preferences
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "user_preferences: insert own" on public.user_preferences
  for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy "user_preferences: update own" on public.user_preferences
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- categories: system rows (user_id null) readable by everyone including
-- anon (guest mode category list); custom rows owner-only; users can never
-- create/modify/delete a system row (with check requires user_id = uid).
grant select on public.categories to anon, authenticated;
grant insert, update, delete on public.categories to authenticated;

create policy "categories: select system or own" on public.categories
  for select to anon, authenticated
  using (user_id is null or (select auth.uid()) = user_id);
create policy "categories: insert own" on public.categories
  for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy "categories: update own" on public.categories
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy "categories: delete own" on public.categories
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- accounts: full owner CRUD.
grant select, insert, update, delete on public.accounts to authenticated;

create policy "accounts: select own" on public.accounts
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "accounts: insert own" on public.accounts
  for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy "accounts: update own" on public.accounts
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy "accounts: delete own" on public.accounts
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- transactions: owner CRUD + category must be system or own.
grant select, insert, update, delete on public.transactions to authenticated;

create policy "transactions: select own" on public.transactions
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "transactions: insert own" on public.transactions
  for insert to authenticated
  with check (
    (select auth.uid()) = user_id
    and (category_id is null or exists (
      select 1 from public.categories c
      where c.id = category_id
        and (c.user_id is null or c.user_id = (select auth.uid()))))
  );
create policy "transactions: update own" on public.transactions
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check (
    (select auth.uid()) = user_id
    and (category_id is null or exists (
      select 1 from public.categories c
      where c.id = category_id
        and (c.user_id is null or c.user_id = (select auth.uid()))))
  );
create policy "transactions: delete own" on public.transactions
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- budgets: owner CRUD + category must be system or own (null = overall).
grant select, insert, update, delete on public.budgets to authenticated;

create policy "budgets: select own" on public.budgets
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "budgets: insert own" on public.budgets
  for insert to authenticated
  with check (
    (select auth.uid()) = user_id
    and (category_id is null or exists (
      select 1 from public.categories c
      where c.id = category_id
        and (c.user_id is null or c.user_id = (select auth.uid()))))
  );
create policy "budgets: update own" on public.budgets
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check (
    (select auth.uid()) = user_id
    and (category_id is null or exists (
      select 1 from public.categories c
      where c.id = category_id
        and (c.user_id is null or c.user_id = (select auth.uid()))))
  );
create policy "budgets: delete own" on public.budgets
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- goals: owner CRUD.
grant select, insert, update, delete on public.goals to authenticated;

create policy "goals: select own" on public.goals
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "goals: insert own" on public.goals
  for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy "goals: update own" on public.goals
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy "goals: delete own" on public.goals
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- goal_contributions: owner CRUD (composite FKs guard goal/transaction).
grant select, insert, update, delete
  on public.goal_contributions to authenticated;

create policy "goal_contributions: select own" on public.goal_contributions
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "goal_contributions: insert own" on public.goal_contributions
  for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy "goal_contributions: update own" on public.goal_contributions
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy "goal_contributions: delete own" on public.goal_contributions
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- recurring_transactions: owner CRUD + category must be system or own.
grant select, insert, update, delete
  on public.recurring_transactions to authenticated;

create policy "recurring_transactions: select own"
  on public.recurring_transactions
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "recurring_transactions: insert own"
  on public.recurring_transactions
  for insert to authenticated
  with check (
    (select auth.uid()) = user_id
    and (category_id is null or exists (
      select 1 from public.categories c
      where c.id = category_id
        and (c.user_id is null or c.user_id = (select auth.uid()))))
  );
create policy "recurring_transactions: update own"
  on public.recurring_transactions
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check (
    (select auth.uid()) = user_id
    and (category_id is null or exists (
      select 1 from public.categories c
      where c.id = category_id
        and (c.user_id is null or c.user_id = (select auth.uid()))))
  );
create policy "recurring_transactions: delete own"
  on public.recurring_transactions
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- bills: owner CRUD (composite FKs guard recurring/paid transaction).
grant select, insert, update, delete on public.bills to authenticated;

create policy "bills: select own" on public.bills
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "bills: insert own" on public.bills
  for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy "bills: update own" on public.bills
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy "bills: delete own" on public.bills
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- reports: backend-generated cache. Users read + delete own; no insert or
-- update policy, so a client cannot forge report figures.
grant select, delete on public.reports to authenticated;

create policy "reports: select own" on public.reports
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "reports: delete own" on public.reports
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- ai_insights: backend-generated. Users read + delete own only.
grant select, delete on public.ai_insights to authenticated;

create policy "ai_insights: select own" on public.ai_insights
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "ai_insights: delete own" on public.ai_insights
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- ai_chat_messages: users insert only their own 'user' messages; assistant
-- replies are written by the backend (service role). No update policy:
-- chat history is immutable from the client.
grant select, insert, delete on public.ai_chat_messages to authenticated;

create policy "ai_chat_messages: select own" on public.ai_chat_messages
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "ai_chat_messages: insert own user message"
  on public.ai_chat_messages
  for insert to authenticated
  with check ((select auth.uid()) = user_id and role = 'user');
create policy "ai_chat_messages: delete own" on public.ai_chat_messages
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- notifications: backend-created. Users read, mark read (update), delete.
-- Note: update policy cannot restrict which columns change; if that ever
-- matters, add a BEFORE UPDATE trigger limiting changes to read_at.
grant select, update, delete on public.notifications to authenticated;

create policy "notifications: select own" on public.notifications
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "notifications: update own" on public.notifications
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy "notifications: delete own" on public.notifications
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- user_devices: owner CRUD (register/refresh/remove own push tokens).
grant select, insert, update, delete on public.user_devices to authenticated;

create policy "user_devices: select own" on public.user_devices
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "user_devices: insert own" on public.user_devices
  for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy "user_devices: update own" on public.user_devices
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy "user_devices: delete own" on public.user_devices
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- subscription_plans: public reference data, no user writes, no prices.
grant select on public.subscription_plans to anon, authenticated;

create policy "subscription_plans: public select"
  on public.subscription_plans
  for select to anon, authenticated
  using (true);

-- user_entitlements: read own only. Writes are backend-only (RevenueCat
-- webhook Edge Function, service role) so Premium cannot be self-granted.
grant select on public.user_entitlements to authenticated;

create policy "user_entitlements: select own" on public.user_entitlements
  for select to authenticated
  using ((select auth.uid()) = user_id);

-- subscription_events: read own only; backend webhook writes.
grant select on public.subscription_events to authenticated;

create policy "subscription_events: select own" on public.subscription_events
  for select to authenticated
  using ((select auth.uid()) = user_id);

-- audit_logs: read own only; append-only backend writes.
grant select on public.audit_logs to authenticated;

create policy "audit_logs: select own" on public.audit_logs
  for select to authenticated
  using ((select auth.uid()) = user_id);
