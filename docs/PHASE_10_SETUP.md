# Phase 10 setup — Ahmed's fixes + account & data controls

Phase 10 has two parts:

1. **Your fixes** — smaller chat writing box; `+` and AI buttons
   only on Home; AI button label flips between **Ask AI** and
   **Add expense using AI** on every app open; AI assistant removed
   from Insights (charts/reports stay).
2. **Account & data controls** — Export my data (full JSON backup
   or transactions CSV as a real file via the share sheet) and
   real **Delete account** through a Supabase Edge Function.

Everything is free. No new migration. One server step is needed
for account deletion (deploy the Edge Function, below) — export
and the fixes work without it.

## A. Deploy the delete-account Edge Function (one time, free)

Deleting an auth user needs Supabase's secret/service-role key.
That key must **never** be in the app, GitHub, or chat — so it
lives only inside this server function. The function checks who
is calling from their login token, deletes only that user's rows,
then deletes the account. Nobody can delete someone else's
account with it.

Dashboard way (no CLI needed):

1. Open your Supabase project → **Edge Functions** (left sidebar).
2. **Deploy a new function** → **Via Editor**.
3. Name it exactly: `delete-account`
4. Delete the sample code, paste the whole contents of
   `supabase/functions/delete-account/index.ts` from this zip.
5. Keep **Verify JWT** ON (the default). Do not turn it off.
6. **Deploy**.

CLI way (if you prefer):

```powershell
supabase functions deploy delete-account
```

No secrets to set: Supabase automatically gives the function
`SUPABASE_URL` and the secret/service-role key. Never copy that
key anywhere.

If the function is not deployed, the app says exactly that
("deploy the delete-account Edge Function… Nothing was deleted")
and deletes nothing — locally or in the cloud.

## B. Run the app

Same defines as Phase 9, full restart after changing defines
(hot reload does not pick them up):

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT-REF.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-OR-PUBLISHABLE-KEY --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR-WEB-CLIENT-ID.apps.googleusercontent.com --dart-define=GEMINI_API_KEY=YOUR-GEMINI-KEY
```

Keys only in your local run command — never in chat or GitHub.

## C. Test checklist

Fixes:

- [ ] Home: AI pill button above `+`, label **Ask AI** (or
      **Add expense using AI**).
- [ ] Force-close the app completely and reopen: the label has
      flipped. Reopen again: it flips back. (Tab switching does
      not change it.)
- [ ] Activity / Plan / Insights / Profile: no `+` button, no AI
      button. Plan's own add buttons (budget/goal/bill/khata)
      still work.
- [ ] Insights: no AI assistant card; category circle, month over
      month, trend, merchants, budget performance still there.
- [ ] AI chat: writing box is one compact line, grows as you
      type, mic/send aligned; keyboard does not cover it.

Export:

- [ ] Profile → **Export my data** → **Full backup (JSON)**:
      share sheet opens with `ai-money-export-<date>.json`; save
      or send it to yourself and open it — accounts, transactions,
      budgets, goals, bills, khata and preferences are inside.
- [ ] **Transactions (CSV)** shares
      `ai-money-transactions-<date>.csv`; opens in a spreadsheet.
- [ ] Works in guest mode too. The file has your financial data —
      share it carefully.

Delete account — **test with a throwaway account first**, never
your main account:

- [ ] Create a test account (email or Google), add a transaction,
      confirm it syncs.
- [ ] Profile → **Delete account** → button stays disabled until
      you type `DELETE` exactly.
- [ ] Confirm: account deleted message, app back in guest mode,
      test data gone from the device.
- [ ] Supabase Dashboard → Authentication → Users: test user is
      gone. Table Editor → `transactions`: its rows are gone.
- [ ] Signing in again with the same email creates a fresh empty
      account (or asks to sign up) — old data does not return.
- [ ] Guest data on the device was not touched.
- [ ] Profile → **Delete data on this device** is different: it
      only wipes the local copy; cloud data syncs back. The
      labels now say so.

## Troubleshooting

- **"Account deletion is not set up on the server yet"** — the
  function is not deployed, or its name is not exactly
  `delete-account`. Redo section A, then retry. Nothing was
  deleted in the meantime.
- **"Your session has expired"** — sign out, sign in again, retry.
- **Export share sheet does not open** — the app copies the
  export to your clipboard instead and tells you; paste it into a
  file. Tell Muse which phone/Android version if it repeats.
- **AI label did not flip** — the app must be fully closed
  (swiped away from recents), not just backgrounded.

## Deferred (not this phase)

RevenueCat subscriptions (needs Play Store budget), Resend/domain
email, push notifications, and moving the Gemini key behind a
server proxy (required before public release — see
docs/PHASE_8_SETUP.md).
