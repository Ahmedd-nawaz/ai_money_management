# Supabase backend — Phase 2 schema

Database schema, Row Level Security (RLS), and seed data for the AI Money
Management app, as versioned SQL migrations. This implements chapter 2 of
the production backend plan
(`production-backend-deployment-plan.pdf`), matched to the Flutter domain
models in `lib/core/models.dart`.

**Status:** code-side preparation only. Nothing here connects the app yet:
no `supabase_flutter` dependency, no Dart code, guest/manual mode is
unchanged, and auth/subscription providers stay "not connected" until
their phases. Applying these migrations to a Supabase project is Ahmed's
manual step — see `docs/PHASE_1_SETUP.md`.

## Layout

```
supabase/
  README.md          this file
  migrations/
    20261225000001_profiles_and_preferences.sql   profiles, user_preferences,
                                                  set_updated_at(), sign-up trigger
    20261225000002_core_finance.sql               accounts, categories, transactions
    20261225000003_planning.sql                   budgets, goals, goal_contributions,
                                                  recurring_transactions, bills
    20261225000004_ai_notifications_audit.sql     reports, ai_insights, ai_chat_messages,
                                                  notifications, user_devices, audit_logs
    20261225000005_subscriptions.sql              subscription_plans, user_entitlements,
                                                  subscription_events
    20261225000006_rls_policies.sql               RLS + grants for every table
    20261225000007_seed_categories.sql            14 system categories + 3 plans
```

19 tables total. Migration filenames sort in apply order; never edit a
migration that has been applied to a shared project — add a new one.

## Schema decisions (and where they differ from the plan)

- **Money is `bigint` minor units** (paisa/cents) + `currency char(3)`
  default `'PKR'`, matching the app models exactly. The plan recommended
  `numeric(14,2)` but allowed integer minor units if documented — this is
  that documentation. Amounts that are magnitudes are `CHECK (> 0)`;
  direction comes from the row `type`.
- **Table names follow the app/task naming** (`accounts`, `goals`,
  `recurring_transactions`, `reports`, `ai_chat_messages`, `audit_logs`,
  `user_devices`) rather than the plan's (`financial_accounts`,
  `savings_goals`, `recurring_rules`, `financial_reports`, `chat_messages`,
  `audit_log`, `devices`). Same tables, same columns in substance.
- **Enum-like fields are `text` + `CHECK`**, not PostgreSQL enums, so new
  values are a small migration. Values mirror the Dart enums
  (`income/expense/transfer/refund`, `posted/pending`,
  `checking/savings/credit_card/cash`, `active/paused/archived`,
  `confirmed/detected/paid`, `weekly/monthly/yearly`).
- **One `transactions` table** for income/expense/transfer/refund. A
  transfer is a single row (`account_id` → `to_account_id`, enforced by
  CHECK), matching the app; `transfer_pair_id` is reserved for a future
  paired-row import model. `refund_of_id` links a refund to its original.
  `deleted_at` is soft-delete for undo/audit; app queries must filter
  `deleted_at is null`.
- **System categories have `user_id NULL`** (the plan's design). RLS lets
  everyone (including anon, for guest mode) read system + own categories,
  and only the owner write custom ones; nobody can create/modify a system
  row from the client. Seeded names/order match `kCategories` in the app.
- **No budget allocations table** — the plan doesn't have one and the app's
  `Budget` is overall-or-one-category, which is exactly the `budgets` row.
- **Cross-user references are blocked structurally**, not just by RLS:
  composite foreign keys like `(account_id, user_id) → accounts(id, user_id)`
  make it impossible to attach a transaction to another user's account even
  if its UUID is known. Category references (system rows have NULL owner)
  are checked in the RLS insert/update policies instead.
- **`user_preferences` mirrors `AppSettings`** with explicit columns
  (theme, notify flags, quiet hours, starting balance, buffer) instead of
  the plan's `notifications jsonb`.
- **No prices anywhere.** `subscription_plans` holds only
  free/premium_monthly/premium_annual + the `premium` entitlement id; the
  stores own pricing and final prices are not decided yet.
- A trigger on `auth.users` auto-creates `profiles` + `user_preferences`
  on sign-up. Guest/manual mode never touches the database.

## RLS model (migration 06)

RLS is enabled on **every** table, and grants are revoked then re-granted
deliberately (policies decide rows, grants decide operations):

| Tables | anon | authenticated |
|---|---|---|
| accounts, transactions, budgets, goals, goal_contributions, recurring_transactions, bills, user_devices | — | full CRUD, own rows only (`user_id = auth.uid()`) |
| profiles, user_preferences | — | select/insert/update own row (no client delete) |
| categories | select system | select system+own; write own custom only |
| subscription_plans | select | select (no writes, no prices) |
| user_entitlements, subscription_events, audit_logs | — | select own only — backend (service role) writes |
| reports, ai_insights | — | select + delete own; backend generates |
| ai_chat_messages | — | select/delete own; insert own `role='user'` only (assistant replies are backend-written) |
| notifications | — | select/update/delete own; backend creates |

The **service-role (secret) key bypasses RLS entirely**. It must never be
in the Flutter app, in git, or in chat — server-side only (Edge Functions /
dashboard). The anon/publishable key is client-safe *because* RLS is on.

## How to apply

### Option A — Supabase CLI (preferred, repeatable)

Requires the Supabase CLI installed and a Supabase project (see
`docs/PHASE_1_SETUP.md`). From the project root:

```bash
supabase link --project-ref <your-project-ref>   # ref is in the dashboard URL
supabase db push                                  # applies pending migrations in order
```

`db push` records applied migrations in the remote project, so re-running
only applies new ones. Apply dev → staging → prod in that order; never
hand-edit a production schema.

### Option B — Dashboard SQL editor (first-time friendly)

1. Open your project in the Supabase dashboard → **SQL Editor**.
2. For each file in `migrations/`, **in filename order 01 → 07**: paste
   the whole file, run it, confirm success before moving to the next.
3. Do not re-run files 01–06 on a project where they already succeeded
   (they are standard migrations, not idempotent DDL). File 07 (seed) is
   safe to re-run: its inserts use `ON CONFLICT DO NOTHING`.

Note: these migrations reference `auth.users` and `auth.uid()`, so they
only run inside a Supabase database (hosted project or the local Supabase
stack), not vanilla PostgreSQL.

## Verifying: the two-user RLS test (plan ch.2.6, non-negotiable)

After applying, prove isolation before building on it. In the dashboard:
**Authentication → Users → Add user** — create two test users (dev project
only), e.g. `a@test.local` and `b@test.local`. Then, using each user's
session (easiest via the app/API once Phase 3 wires auth, or with
`supabase` local stack + SQL `set role authenticated` and a JWT claim),
verify:

| Test | Expected |
|---|---|
| User A inserts an account + transaction | succeeds; profile/preferences rows auto-created |
| User B selects A's transaction by id | **0 rows** |
| User B updates/deletes A's budget or transaction | **0 rows affected** |
| User A inserts a row with `user_id` = B | rejected (RLS `WITH CHECK`) |
| Anon key reads `transactions` | denied; anon reads `subscription_plans` + system `categories` OK |
| User tries to insert own `user_entitlements` row (Premium) | denied — backend only |
| User tries to edit a system category | 0 rows affected |

Re-run on every schema change; automate later with `supabase test db`
(pgTAP) in CI.

> These migrations were executed and the tests above were run against a
> throwaway PostgreSQL 16 with a stubbed Supabase `auth` schema before
> delivery (all passed). That validates SQL + policy logic, but it is not
> a substitute for running them on the real dev project and repeating the
> two-user test there.

## Seed notes

- 14 system categories = `kCategories` in `lib/core/models.dart`
  (Salary/Business are `income`, Transfer is kind `transfer`, rest
  `expense`). If the app list changes, add a new seed migration — don't
  edit 07 after it has been applied anywhere shared.
- 3 subscription plans with the `premium` entitlement id matching
  `AppConfig.premiumEntitlementId`. No prices, by design.
