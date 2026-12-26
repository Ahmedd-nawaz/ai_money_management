# Phase 6B — Planning sync + fixes setup & test guide

Phase 6B syncs **budgets, savings goals, and bills/recurring** to
Supabase, on top of Phase 6A core sync (accounts, transactions,
categories, preferences). It also fixes everything Ahmed reported
from his 6A test on 2026-12-27:

- **Undo works again, both ways.** Delete → Undo brings the entry
  back; add → Undo removes it. This also works after the change has
  already synced (the undo propagates to the cloud). Root cause:
  the snackbar's Undo action used the Add sheet's / detail screen's
  `ref` after that screen had been popped and disposed, so tapping
  Undo threw an error and did nothing.
- **Undo text is white in dark theme** (it was near-black on the
  dark snackbar). Snackbar content and action are white in both
  themes.
- **Chart colors:** income bars green, expense bars light red, with
  matching legend.
- **Add Transaction sheet** (and every other bottom sheet) now pads
  for Android's system navigation buttons, so the Add
  income/expense button is never hidden behind them. The system
  navigation stays visible — no immersive/hide mode, which can
  surprise and fight the keyboard.
- **Login / Sign-up:** "Continue with phone number" is removed
  (phone OTP was skipped), "Continue with Google" moved below the
  email form under an "or" divider, with the original multicolor
  Google "G" logo. Phone is also removed from Profile → Connected
  sign-in methods.

Nothing here costs money. Phone OTP remains skipped.

## One dashboard step: migration 09

The planning tables (`budgets`, `goals`, `bills`) had no
soft-delete column, so deletes could not propagate or be undone
through sync, and the schema did not allow the app's "Quarterly"
bill cadence. Migration
`supabase/migrations/20261227000009_planning_sync.sql` fixes both.
It is idempotent (safe to run twice) and changes no existing data.

Apply it **before** testing 6B sync, either way:

- Supabase Dashboard → **SQL Editor** → paste the whole file → Run, or
- `supabase db push` from the project folder (if the CLI is linked).

If you skip it, sync will fail with a clear message naming
migration 09, and your data stays safe on the device.

No other dashboard work: no new keys, no settings. Dashboard
settings alone do not connect the app — the `--dart-define` values
in the run command do. Never put the service-role/secret key in
the app or in chat.

## Run command

Same values as Phase 4/6A (full restart after changing defines —
hot reload does not pick them up):

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT-REF.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-OR-PUBLISHABLE-KEY --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR-WEB-CLIENT-ID.apps.googleusercontent.com
```

## How planning sync behaves

Same rules as 6A: local-first, guest planning data is claimed on
sign-in exactly once (re-login does not duplicate), offline changes
queue and upload later, last-write-wins per record (with a
2-minute clock-skew tolerance so a delete/undo made seconds after
a sync is not beaten by the server timestamp), deletes propagate
as soft deletes (`deleted_at`), sign-out hides the account's data.

Budget specifics: the database allows **one budget per category**,
so if the cloud already has a Groceries budget created on another
device, this device's Groceries budget merges into that row
(later edit wins) instead of duplicating or erroring. An overall
budget (no category) works the same way.

Goals sync name/target/already-saved/target date/status. Bills
sync name/amount/due date/cadence (including Quarterly)/state/
is-income; marking a bill paid syncs both the bill and its expense
transaction.

## Test checklist

Fixes first:

1. **Undo after delete:** Delete a transaction (swipe in Activity,
   and once from the transaction detail screen), tap **Undo** —
   the entry returns both times.
2. **Undo after add:** Add an income, tap **Undo** — it disappears.
   Repeat in dark theme: the Undo text is clearly white.
3. **Undo after sync:** Add an expense, wait for Profile → Cloud
   sync = Synced (or tap Sync now), then delete it and tap Undo —
   it stays. Check Table Editor: its row has `deleted_at` empty.
4. **Chart:** Home → Income and expenses: income bars green,
   expense bars light red, legend matches (check dark theme too).
5. **Sheet button:** Open Add transaction and scroll to the bottom —
   the Add expense/income button sits fully above the phone's
   navigation buttons and is tappable.
6. **Auth screens:** Log out, open Log in and Create account: no
   phone option; Google button is below the form with the colorful
   Google "G"; Google sign-in still works.

Then 6B sync (migration 09 applied):

7. **Upload:** Logged in, add a budget, a goal, and a bill. Sync,
   then confirm rows in Table Editor → `budgets`, `goals`, `bills`.
8. **Sign out / in:** Sign out — budgets/goals/bills disappear
   (clean guest). Sign back in — they return, each exactly once in
   Table Editor.
9. **Guest merge:** Sign out, add a guest goal, sign in — it
   appears in your account and in `goals` once. Sign out/in again —
   still once.
10. **Airplane mode:** Airplane mode on, edit a budget amount
    (Profile shows Offline). Airplane mode off, Sync now — the new
    amount is in `budgets`.
11. **Delete:** Delete a bill, sync, confirm `deleted_at` is filled
    in `bills`. Delete a goal and check `goals` the same way.

## Troubleshooting

- **"A sync column is missing… Apply migration 09":** exactly that
  — run the SQL file above, then Sync now.
- **Profile says "On this device only" while logged in:** the app
  was run without the `--dart-define` values, or only hot
  reloaded. Stop and run the full command.
- **Row-level security / tables not found:** migrations missing on
  the project the URL/key point to; confirm URL and anon key come
  from the same project (Project Settings → API).
- **Anything else:** run debug (`flutter run`, not `--profile`),
  reproduce, paste the terminal line starting with `[sync]` plus
  the Profile sync message. It contains only an operation and
  error code — no amounts, names, or keys. Never paste your anon
  key, client secret, or password.
