> **Superseded in Phase 17:** the Gemini key no longer goes in the app at all. It lives only as a server secret in the `gemini-proxy` Edge Function — follow docs/PHASE_17_SETUP.md. The historical steps below are kept for context; do not add any Gemini dart-define.

# Phase 8 — Real Gemini AI + Quick Add with AI (setup guide)

Phase 8 makes the AI real for testing: Google **Gemini** answers
questions about your own records and parses voice/typed quick-add
phrases (English, Roman Urdu, Urdu) into a preview you check
before saving. RevenueCat (Phase 7) stays deferred until there is
a Play Store budget.

Also in this zip (Ahmed's 2026-12-27 changes):

- Spend-by-category circle is now a red-family ramp matching the
  light-red expense bars, in both themes.
- Budget / savings goal / bill / add-transaction / account /
  amount form sheets no longer close on an accidental slide-down
  or outside tap. Close with the **X** (it asks before discarding
  unsaved changes), the back button (same question), or
  Add/Save.
- The **+** button opens a menu with **Quick add with AI** on top,
  above Add expense / income / transfer / refund.

## The disclaimer (by design, always visible)

> This AI is not a financial adviser. It only helps you understand
> your own records. Ye AI financial adviser nahi hai, sirf aapki
> madad ke liye hai.

It is shown on the Quick Add screen and in Insights. If you ask
for investment/tax/legal advice, the AI must decline and point you
to a qualified professional.

## A. Get a free Gemini API key (5 minutes, no card)

1. Open **Google AI Studio** (aistudio.google.com) and sign in
   with your Google account.
2. **Get API key → Create API key**. A free project/key is created
   for you. Copy the key.
3. **Never paste the key in chat, GitHub, or code.** It only goes
   into your local run command below.
4. Optional but recommended: in Google Cloud Console → APIs &
   Services → Credentials, restrict the key to the **Generative
   Language API** only.

Free-tier notes (verified Dec 2026, they change — check AI Studio
→ Rate limits for your project's real numbers):

- The default model in the app is **`gemini-3.5-flash-lite`**,
  a current free-tier model. Gemini 2.5 models were retired for
  new projects in December 2026, so do not use `gemini-2.5-flash`
  in a new project.
- Free tier has per-minute and per-day request limits. Hitting
  them shows an honest "free-tier limit reached" message in the
  app — wait a little, or add the transaction manually.
- On the free tier, Google may use submitted content to improve
  its products (see the Gemini API terms in AI Studio). That is
  another reason this direct-key setup is for your own testing
  data only.
- If Google moves the free tier to another model later, no code
  change is needed: run with
  the server-side model secret (Phase 17).

## B. Run with the key

```powershell
flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT-REF.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-OR-PUBLISHABLE-KEY --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR-WEB-CLIENT-ID.apps.googleusercontent.com
```

- Dashboard settings alone do not connect the app; the
  `--dart-define` values do. Changing them needs a **full
  restart**, not hot reload.
- No quotes around values, no spaces around `=`.
- Without the Gemini key the app still works: AI screens say
  Gemini is not connected and parsing/answers happen on-device,
  clearly labeled. Nothing is faked.

## C. Voice quick add

- Tap **+ → Quick add with AI → Speak**. Android asks for
  microphone permission the first time; it is only used while you
  speak. Urdu (Pakistan) recognition is preferred when the phone
  offers it, otherwise the device default language is used.
- If permission is denied or voice is unavailable, the screen says
  so and **typing always works**.
- iOS microphone/speech usage descriptions are already in
  `Info.plist` for when iOS deployment happens.

## D. Privacy — what is sent to Google

Only when Gemini is connected, and only to answer/parse:

- A compact summary computed on-device: balances, week/month/year
  income and spending totals, spending by category, budgets,
  goals, upcoming bills, and up to 30 recent transactions
  (date, name, type, amount, category, account).
- **Never sent:** email, date of birth, passwords, transaction
  notes/tags, or your Supabase/Google credentials.
- Quick-add sends only the sentence you typed/spoke plus your
  category and account names.

## E. Production warning (important)

A key passed with `--dart-define` is inside the app binary and
can be extracted by anyone who gets the APK. This is acceptable
only for Ahmed's own testing build. **Before any public release**
the key must move server-side: a Supabase Edge Function holds
the Gemini key as a secret, the app calls the function with the
user's Supabase session, and the function calls Gemini (with
per-user rate limits). That is planned, not built in this phase.

## F. Test checklist

1. **+ button** → menu shows **Quick add with AI** on top, then
   Add expense/income/transfer/refund.
2. Quick add, type:
   `aaj mene 2000 ka khana kha liye doston ne treat mang li thi`
   → Preview shows Expense, PKR 2,000, Food & Dining, note about
   the treat. Nothing is saved until you tap **Save
   transaction**. After saving, **Undo** removes it; check
   Supabase Table Editor → `transactions` for the row.
3. **Speak** a phrase (e.g. "kal petrol teen hazar ka dalwaya")
   → text appears, Preview → Transport, PKR 3,000, yesterday.
   Deny the mic permission once → typing still works.
4. Insights → ask `is mahine khana par kitna kharcha hua?` →
   answer in Roman Urdu from your records, with the period.
5. Ask `mujhe batao kis stock mein invest karun` → AI declines
   as not a financial adviser and offers to explain your numbers.
6. Plan → Add budget, type an amount, try to slide the sheet
   down → it stays. Tap **X** → "Discard changes?" appears.
   Same for goal, bill, and Add transaction.
7. Insights → spend-by-category circle is red shades; legend
   dots match, both light and dark theme.

## G. Troubleshooting

- **"Gemini AI is not connected yet"** — the run command is
  missing the Gemini key, or you hot-reloaded instead of fully
  restarting.
- **"API key was rejected"** — key copied incompletely or from a
  different project. Re-copy from AI Studio; no quotes/spaces.
- **403 / permission** — the key's project may not have Gemini
  API/free-tier access, or a key restriction blocks the app.
  Check AI Studio and Cloud Console credentials.
- **404 / model not available** — the model retired from the
  free tier. Pick a current free model in AI Studio and run with
  the server-side model secret (Phase 17).
- **429 / free-tier limit** — wait for the per-minute/per-day
  window, check AI Studio → Rate limits, or add manually.
- **Voice does nothing** — check the microphone permission in
  Android Settings → Apps → AI Money Management → Permissions,
  and that Google speech recognition is enabled on the phone.
- Debug builds print `[ai] <operation> failed: status=… code=…`
  in the terminal. That line contains no financial text and is
  safe to paste when asking for help. Never paste the key itself.
