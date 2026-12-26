# Phase 6A — Core data sync setup & test guide

Phase 6A syncs **accounts, transactions, categories, and preferences**
(currency, starting balance, safety buffer, appearance, notification
preferences) between the app and your Supabase project. Budgets,
goals, and bills are still stored only on the device until Phase 6B
(they are kept separate per account on the device, so signing out
does not show them to a guest or another user).

Phone OTP (Phase 5) was skipped by decision — nothing in this phase
needs it, and nothing here costs money.

## What you need to do in dashboards

**Nothing.** No new migration, no dashboard setting, no new keys.
The tables from Phase 1/2 (`accounts`, `transactions`, `categories`,
`user_preferences`, `profiles`) already match the app, including
`updated_at` timestamps and soft-delete columns. You only extract
the zip, commit, push, and run with the same `--dart-define` values
you already use.

## Run command

Same values as Phase 4 (full restart after changing defines — hot
reload does not pick them up):

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT-REF.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-OR-PUBLISHABLE-KEY --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR-WEB-CLIENT-ID.apps.googleusercontent.com
```

Without these defines the app stays in honest guest mode and nothing
syncs. Dashboard settings alone do not connect the app; the defines
above are what connect it. Never put the service-role/secret key in
the app or in chat.

## How sync behaves (so test results make sense)

- **Guest data is claimed on sign-in.** Accounts/transactions you
  created as a guest upload into your account the first time you log
  in, exactly once — logging out and back in does not duplicate
  them. After a successful upload the guest copy is cleared, so
  signing out shows a clean guest mode, not a copy of your data.
- **The empty starter "Cash" account never duplicates.** If your
  account already has accounts, an untouched empty Cash from guest
  mode/another device is dropped. A Cash account with transactions
  is real data and is always kept.
- **Nothing is silently deleted.** If both the device and the cloud
  have records, the result is the union. If the same record was
  edited in two places, the later edit wins (last-write-wins).
- **Offline is fine.** Changes save on the device first and upload
  when you are back online (Profile → Cloud sync shows the state).
  Sync also runs on sign-in, app start, app resume, and via
  **Sync now**.
- **Deletes propagate** as soft deletes (`deleted_at` /
  `archived_at` in the database). Undo right after deleting cancels
  the delete before it syncs.
- **Sign-out hides your data.** The next person/guest on the device
  sees guest data only. Your cache and any unsynced changes stay
  stored under your account and resume on next sign-in.
- **Refunds** keep their type and reduce spending exactly as before;
  transfers never count as spending. Calculations did not change.

## Test checklist

1. **Upload:** Log in, add an expense. Wait a few seconds, then in
   Supabase Dashboard → Table Editor → `transactions`, confirm a row
   with your amount (in paisa/minor units) and type `expense`.
   Profile → Cloud sync should say **Synced**.
2. **Sign out / in:** Sign out — your transactions should disappear
   (clean guest). Sign back in — they return, and Table Editor still
   shows each transaction only once.
3. **Guest merge:** Sign out, add a guest transaction, sign in. It
   should appear in your account and in Table Editor once. Sign out
   and in again — still once.
4. **Airplane mode:** Turn on airplane mode, add a transaction
   (Profile shows Offline). Turn airplane mode off, tap **Sync now**
   (or wait ~30 seconds) — it uploads and shows Synced.
5. **Delete:** Delete a transaction, sync, and confirm its row in
   Table Editor now has `deleted_at` filled. Delete another and tap
   Undo immediately — it stays, with `deleted_at` empty.
6. **Preferences:** Change currency or safety buffer, sync, then
   check `user_preferences` / `profiles` in Table Editor.
7. **Account:** Add an account, sync, confirm the row in `accounts`.

## Troubleshooting

- **Profile says "On this device only" while logged in:** the app
  was probably run without the `--dart-define` values, or only hot
  reloaded. Stop the app and run the full command above.
- **"Sync was blocked by database permissions (row-level
  security)":** the database policies rejected the write. Your data
  is safe on the device. This usually means migrations were not
  fully applied to this project — check that migrations 01–08 ran
  (Table Editor should list `accounts`, `transactions`,
  `categories`, `user_preferences`, `profiles`).
- **"Sync tables were not found":** same cause — migrations missing
  on the project the URL/key point to. Confirm the URL and anon key
  come from the same project (Project Settings → API).
- **Anything else:** run in debug mode (`flutter run`, not
  `--profile`), reproduce, and paste the terminal line starting
  with `[sync]` plus the Profile sync message. That line contains
  only an operation and error code — no amounts, names, or keys.
  Never paste your anon key, client secret, or password.
