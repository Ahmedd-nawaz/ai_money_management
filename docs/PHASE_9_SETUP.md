# Phase 9 setup — sync fix, AI chat, Udhar Khata

Phase 9 fixes the "Sync needs attention" error, turns the AI into
a full WhatsApp-style chat (send button, message auto-adds, no
preview/approval), and adds the Udhar Khata loan ledger.

## A. FIRST: apply migrations 09 + 10 (one paste, free)

Your sync error was because migration 09 was never applied. The
app now keeps core sync (accounts/transactions) running even
without it, and budgets/goals/bills + Udhar Khata stay safely on
the device — but to sync them, apply the SQL once:

1. Open your Supabase project → **SQL Editor** → **New query**.
2. Paste the ENTIRE SQL block below (it is also saved as
   `supabase/apply_migrations_09_10.sql` in the project).
3. Click **Run**. It is idempotent — running it twice is safe.
4. Back in the app, Profile → Cloud sync → **Sync now** (or just
   reopen the app). The "one step left" status should become
   "Synced" by itself; queued budgets/goals/bills/khata upload
   automatically. No data is lost either way.

```sql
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
```

## B. What changed

- **Sync**: a missing planning/khata table or column no longer
  blocks core sync. Profile shows a calm "Synced — one step
  left" with the exact next step, pending records stay queued,
  and every sync re-checks, so it recovers automatically once
  the SQL above is applied. The app cannot apply migrations
  itself — only you can, in your Supabase project.
- **AI button**: floats ABOVE the + button (bottom-right, like
  WhatsApp's Meta AI button). The + menu now has only manual
  expense/income/transfer/refund. Example chips reduced to two.
- **AI chat**: full chat screen, send button, mic button.
  Sending a transaction message adds it immediately — no
  preview, no approval. The AI replies with a confirmation card
  showing exactly what was added, with **Undo** and **Edit**.
  Questions ("Ahmed ko kitne dene hain?") are answered from your
  records. Ambiguous messages (no amount) get a clarification
  question and add nothing. Low-confidence parses also ask
  instead of guessing. Chat history is saved per account on the
  device; clear it from the chat menu.
  - Direction examples the AI understands (Gemini + on-device):
    "Ahmed se 5000 udhar liye hain aaj" (money in, you owe Ahmed),
    "Ahmed ko 2000 de diye hain" (money out; repayment if you
    owed Ahmed, else a new loan), "Ahmed ko 2000 wapas kar diye"
    (repayment given), "Ahmed ne 2000 wapas kar diye"
    (repayment received).
  - Disclaimer stays visible: ye AI financial adviser nahi hai,
    sirf aapki madad ke liye hai.
- **Udhar Khata** (Plan tab): per-person hisaab with date + time
  history, remaining balance (dene hain / lene hain), totals,
  manual add/edit/delete with undo. Every entry moves the chosen
  account balance through a linked "Udhar" transaction, but
  principal is NOT counted as income or spending in reports —
  borrowed money is not earnings, lending is not an expense.
  Syncs to Supabase after migration 10; guest khata merges into
  your account on sign-in (same name = same person).

## C. Run

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT-REF.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-OR-PUBLISHABLE-KEY --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR-WEB-CLIENT-ID.apps.googleusercontent.com --dart-define=GEMINI_API_KEY=YOUR-GEMINI-KEY
```

Keys stay local only — never in chat, GitHub, or code. Full
restart after changing defines.

## D. Test checklist

1. Apply the SQL in section A, Sync now: status becomes Synced,
   budgets/goals/bills rows appear in Table Editor.
2. AI button sits above +, + menu has no AI item.
3. Chat: send "Ahmed se 5000 udhar liye hain aaj" → auto-added,
   card shows PKR 5,000 dene hain. Plan → Udhar Khata shows
   Ahmed, total dene 5,000.
4. Send "Ahmed ko 2000 de diye hain" → balance 3,000 dene hain.
5. Ask "Ahmed ko kitne dene hain?" → grounded answer 3,000.
6. Tap Undo on a confirmation card → entry removed, balance
   restored. Edit opens the khata/transaction.
7. Send "Ahmed ko paise de diye" (no amount) → AI asks, nothing
   added.
8. Khata manual entry from Plan, edit it, delete + Undo.
9. Sign out (khata hidden), sign in (khata back once, no
   duplicates; `khata_people`/`khata_entries` rows in Table
   Editor).

## E. Troubleshooting

- Still "one step left": the SQL did not run on this project, or
  ran on a different project. Re-run section A on the project
  whose URL is in your run command, then Sync now.
- AI answers on-device: GEMINI_API_KEY missing from the run
  command (full restart needed). Direction/khata still works
  on-device.
- Nothing here costs money: Supabase free tier + Gemini free
  tier, same as before.
