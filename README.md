# AI Money Management

A premium, calm, local-first AI money management app built with Flutter.
Phase 17 (docs/PHASE_17_SETUP.md): Gemini finish line — the key
moved behind the `gemini-proxy` Supabase Edge Function (server
secret only, JWT-verified, signed-in only; guests keep the
on-device parser + sign-in prompt), per-user daily AI limit
(migration 17 `ai_usage`, 50/day), and the Gemini dart-define is
gone from the app entirely. Dirty-form dialog redesigned as
stacked 52dp choices; zero language leakage pass (English /
Roman Urdu / Urdu everywhere incl. guided zakat, errors,
notifications, AI confirmations) with leakage tests; login/
signup centered logo + Welcome back + localized taglines;
splash loading screen shows logo, app name, then spinner
(Android 12 native splash stays icon-only by OS design);
tasteful motion (page transitions, list stagger, press scale,
AI pill, chart draw-in, success check, drawer) with reduced
motion respected. Run WITHOUT any Gemini dart-define.

Phase 16 (docs/PHASE_16_SETUP.md): major language — everything
follows English/Roman Urdu/اردو incl. AI replies + notifications;
cash box and starting-balance setting removed (value folded into
Cash, total unchanged); Plan tab removed, center raised + in nav,
Plan in hamburger menu, AI pill bottom-right Home-only with
rotating phrases; Home header bold app name, other tabs tab name;
privacy bottom-inset fix; 6 skill repos installed as distilled
custom skills and implemented; Rive assessed (runtime MIT/free,
editor export splash on free plan — equivalent Flutter animation
shipped, no fake .riv). No migration.
Phase 15 (docs/PHASE_15_SETUP.md, research
docs/RESEARCH_PHASE15_ALIVE.md): fixed pinned header (menu + app
name, same size every tab); AI chat rides the keyboard; CASH-ONLY
hisaab — bank/Easypaisa/JazzCash accounts removed, existing
balances/history merged into Cash (note "via ...", sync
tombstones, no migration needed); AI knows the whole app (manual
in prompt + on-device help) and fetches today's gold/silver rate
itself (free no-key international sources, source+date labelled,
manual sarafa override, never invented); alive Home (greeting,
forgiving weekly consistency, one insight, animated balance,
haptics) and personal Roman Urdu notifications with Mark paid /
Remind tomorrow actions. No dark patterns.
Phase 14 (docs/PHASE_14_SETUP.md, audit docs/DESIGN_AUDIT_PHASE14.md):
Mark-paid commitment no longer resurrects after sync (Phase 13
records now queue in the sync coordinator); due-date confirm
"de diye ya nahi?" with snooze; Android back goes back (tab ->
Home -> exit, dirty forms ask Save entry / Delete / Keep
editing); user-changeable language English / Roman Urdu / Urdu
script (RTL, bundled Noto Nastaliq Urdu); branded app icon +
splash with app name and loader (no Flutter logo); skeleton
loading; guided zakat in AI chat (asks gold/silver, explains
per-tola rate, never invents a live rate); hamburger menu with
Udhar Khata, Committee/BC, Zakat Calculator — Plan keeps budgets,
savings goals, bills & recurring, cash flow. Migration 14.
Phase 13 (docs/PHASE_13_SETUP.md): future khata commitments,
committee/BC tracker, zakat calculator, 30-day trash.
Migration 13.
Phase 12 (docs/PHASE_12_SETUP.md, research docs/RESEARCH_PHASE12.md):
AI Plan intents (goals/budgets/bills from chat, never expenses),
manual Easypaisa/JazzCash/bank account presets (Cash always on,
not connected to any bank), local notifications (bills, khata due
dates, budgets), khata repayment due dates, full category legend,
friendly Roman Urdu AI personality. Migration 12.
Phase 11 (docs/PHASE_11_SETUP.md): AI chat memory (history sent
to Gemini + on-device pending intent, Roman Urdu manga/hazar),
mic text clears on send, distinct stable color per category in
Insights, design audit (docs/DESIGN_AUDIT_PHASE11.md).
Phase 10 fixes (docs/PHASE_10_FIXES.md): local wipe no longer
soft-deletes cloud data (re-downloads instead; restore SQL for
already-affected rows), branded splash/loading instead of a
black screen, change password verifies the old password first,
Google-only accounts hide Change email/password, and account
deletion needs migration 11 grants + function redeploy.

Phase 10: account & data controls — Export my data (full JSON
backup or transactions CSV shared as a file) and real Delete
account via the delete-account Supabase Edge Function
(type-DELETE confirm; service-role key stays server-side; local
cache cleared only after the server confirms), updated privacy
screen, plus Ahmed's fixes: compact chat writing box, + and AI
buttons only on Home, AI button label alternating "Ask AI" /
"Add expense using AI" on every app open, and the AI assistant
removed from Insights. Phase 9: WhatsApp-style AI chat (labeled
AI button floating above the + FAB on Home; send a message and
the entry auto-adds with an Undo/Edit confirmation card — no
preview/approval; udhar direction understanding in Roman Urdu;
grounded answers; clear not-a-financial-adviser disclaimer; real
Gemini via server proxy since Phase 17, labeled on-device fallback) plus Udhar Khata, a per-person
borrow/lend/repay ledger with date+time history and remaining
balances (principal moves account balances but is excluded from
income/spending reports). Sync degrades gracefully: if migrations
09+10 are not applied, core sync continues and planning/khata
queue safely on-device until they are (docs/PHASE_9_SETUP.md has
the one-paste SQL).
plus complete local features, real Supabase email/password
auth (required name, 18+ date-of-birth age gate at sign-up,
verification, reset, change email/password, show/hide password),
native Google sign-in with account linking and a one-time
date-of-birth completion for Google accounts, and full data sync —
accounts, transactions, categories, preferences, budgets, goals and
bills sync to Supabase when signed in (guest data is claimed on
sign-in, offline changes queue and upload later, deletes propagate
as soft deletes; migration 09 adds the planning soft-delete
columns). All of it activates when configured via --dart-define.
See docs/PHASE_3_SETUP.md, docs/PHASE_4_SETUP.md,
docs/PHASE_6A_SETUP.md, docs/PHASE_6B_SETUP.md,
docs/PHASE_8_SETUP.md, docs/PHASE_9_SETUP.md and docs/PHASE_10_SETUP.md. Phone OTP
(Phase 5) was skipped by decision and its buttons were removed.
The age gate is self-declared date of birth,
not identity/KYC verification; date of birth is stored only on the
user's own profile row and never shown publicly. Without
configuration the app runs in honest guest mode. Phone OTP and
billing arrive in later phases, if ever.

## Phase 0 scope

**Working now (all data stored locally on the device):**

- Home dashboard: total balance with included-accounts definition,
  available-to-spend with a full "How this is calculated" breakdown,
  weekly/monthly/yearly income-vs-expenses reports, upcoming bills,
  left-of-budget, recent activity, one evidence-backed next action,
  clear Add Expense / Add Income buttons.
- Activity: searchable/filterable history grouped by day, transaction
  detail with category correction, income/expense/transfer/refund types
  (transfers never count as spending, refunds reduce spending),
  pending/posted status, notes/tags, swipe-to-delete with undo.
- Plan: overall + category budgets (with rollover), savings goals with
  required monthly pace, pause/archive, bills & recurring payments with
  mark-paid, and a labeled 30-day cash-flow estimate.
- Insights: spending by category (red donut) and merchant, comparable
  month-over-month, budget performance, 30-day balance trend. (The
  AI assistant was removed from Insights in Phase 10.) On Home, the
  labeled AI button above the + FAB — label alternating "Ask AI" /
  "Add expense using AI" per app open — opens a full chat: speak or
  type in English/Roman Urdu/Urdu, send, and the entry auto-adds
  with an Undo/Edit confirmation card. The + and AI buttons show
  only on Home. Plan also has Udhar Khata: per-person
  borrow/lend/repay hisaab with date+time history and dene/lene
  balances.
- Profile: manual accounts (checking/savings/credit card/cash) with
  included-in-overview toggles, currency (PKR default), starting
  balance, safety buffer, System/Light/Dark appearance, notification
  preferences, Export my data (full JSON / transactions CSV file
  via share sheet), privacy/help, delete-data-on-device, and
  Delete account (Edge Function, signed-in).
- Welcome/onboarding, Login/Sign Up (email/password form, then
  Continue with Google with the official Google logo below it),
  connected sign-in methods, and Free vs Premium Monthly/Annual plan
  comparison screens.

**Honest limitations (by design, not bugs):**

- Email and Google auth are real when configured (Phases 3-4);
  phone OTP was skipped and removed from the UI. Passwords are
  handled only by Supabase Auth, never stored by the app. Guest /
  manual mode is fully usable; signing in claims guest data
  (accounts, transactions, budgets, goals, bills) into the account
  and syncs it (Phases 6A/6B).
- No bank linking and no push-notification delivery (preferences
  are saved only).
- Premium prices are placeholders ("Price to be announced") in
  `lib/app/config/app_config.dart`. No billing is connected; core data
  is never locked behind a plan.
- The AI assistant is not a financial adviser. With a Gemini key
  supplied locally it answers only from a compact summary of your
  records (never email/DOB/passwords/notes); without a key it falls
  back to deterministic on-device answers, labeled as such. The
  direct client key is testing-only — production must proxy via a
  Supabase Edge Function (docs/PHASE_8_SETUP.md).
- The app starts empty (one zero-balance Cash account). No demo or
  fake financial data is presented as real.

## Prerequisites

- Flutter SDK 3.50.x (Dart 3.14.x). This project is verified with
  Flutter 3.50.4 / Dart 3.14.4.
- VS Code with the **Flutter** and **Dart** extensions
  (recommendations are in `.vscode/extensions.json`).
- An Android emulator/device, or Xcode + iOS simulator on macOS.

Check your setup with `flutter doctor`.

## Run it

1. Extract the zip.
2. Open the extracted `ai_money_management` folder in VS Code
   (File → Open Folder).
3. In the VS Code terminal:

   ```bash
   flutter pub get
   flutter run
   ```

   Or press F5 (launch configurations are in `.vscode/launch.json`).

4. Verify quality gates any time:

   ```bash
   flutter analyze
   flutter test
   ```

## Performance testing

Debug builds (`flutter run`, `assembleDebug`) are inherently slow and
janky — JIT compilation, assertions, and debug instrumentation are all
active, so scrolling and animations will not feel like the real app.
Judge smoothness only in profile or release mode:

```bash
flutter run --profile        # on a real device, near-release speed
flutter build apk --release  # installable release build
```

See `docs/DESIGN_AUDIT.md` for the 2026-12-25 design/performance
audit (bottom-right FAB, hierarchy, contrast measurements, rebuild
and persistence fixes).

## Project structure

```text
lib/
  main.dart                  App entry; loads local data, runs the app
  app/
    app.dart                 MaterialApp, shell, 5-item bottom nav + FAB
    theme.dart               Design tokens (light/dark palettes, spacing…)
    config/app_config.dart   Plan placeholders + provider feature flags
  core/
    models.dart              Domain models (money = integer minor units)
    calculations.dart        Pure, unit-tested financial rules
    money.dart               Currency formatting/parsing
    app_state.dart           Riverpod controller + local JSON persistence
  features/
    home/ activity/ plan/ insights/ profile/
    transactions/            Add sheet + transaction detail/edit
    auth/                    Auth screens + AuthService interface
    subscription/            Plans screen + SubscriptionService interface
  shared/
    widgets.dart             Section cards, rows, empty states, dialogs
    charts.dart              Custom-painted bar/donut/trend charts
test/
  calculations_test.dart     Hand-computed financial-rule tests
  widget_test.dart           Exactly-5-nav + separate FAB acceptance test
docs/
  PHASE_0_NOTES.md           Decisions, stubbed vs real, roadmap
```

Dependencies are intentionally minimal: `flutter_riverpod` (state),
`shared_preferences` (local persistence), `intl` (formatting),
`material_ui` (Material components). Charts are custom-painted;
there is no chart package.

## Design system

Premium Apple-inspired fintech, original identity:

- Light: background `#F5F6F8`, surface `#FFFFFF`, primary text
  `#17191C`, secondary `#666E77`, accent `#287D69`, borders `#E8EAED`.
- Dark: background `#0B0D0F`, surface `#15191D`, elevated `#1C2227`,
  primary `#F5F6F7`, secondary `#929AA3`, accent `#8BCEB8`, subtle
  low-opacity white borders.
- Accent used sparingly; no gradients/glow/glassmorphism; slim grouped
  cards and list sections; one outline icon family; tabular figures
  for money; System/Light/Dark appearance in Profile (persisted).
- Bottom navigation has **exactly five** destinations — Home,
  Activity, Plan, Insights, Profile. The **+** Add Transaction button
  is a separate circular FAB in the bottom-right corner just above
  the tab bar (moved from center on 2026-12-25 so it never covers
  Plan), not a navigation item.

## App identity (change before store release)

- Android `applicationId`: `com.ahmed.ai_money_management`
  (`android/app/build.gradle.kts`).
- iOS bundle identifier: `com.ahmed.aiMoneyManagement`
  (Xcode → Runner target → Signing & Capabilities).
- Change these to your final IDs before publishing; they cannot be
  changed after store release.

## Create the GitHub repository and push

1. On GitHub, create a new **empty** repository (no README/.gitignore —
   this project already has them), e.g. `ai-money-management`.
2. In the project folder:

   ```bash
   git init
   git add .
   git commit -m "Phase 0: local-first Flutter money management app"
   git branch -M main
   git remote add origin https://github.com/<your-username>/<your-repo>.git
   git push -u origin main
   ```

3. Send the repository link back so the next phases can continue from
   the repo.

`.gitignore` already excludes `.env`, build output, `.dart_tool/`, and
signing keys. Never commit real API keys or secrets; future variables
are listed as placeholders in `.env.example`.

## Next phases

Per the production backend & deployment plan: Supabase auth +
PostgreSQL with Row Level Security, Resend transactional email,
Cloudflare domain/DNS, and RevenueCat subscriptions with
server-verified entitlements — implemented in sequence behind the
existing `AuthService`, `SubscriptionService`, and
`AiAssistantService` interfaces. See `docs/PHASE_0_NOTES.md`.


## Remaining paid launch items (honest status)

Everything above runs on free tiers. Public launch still needs
money Ahmed has deferred, in roughly this order:

1. Domain + Resend/custom SMTP for branded auth email (free
   Supabase email works for testing, with rate limits).
2. Google Play Console developer fee + RevenueCat for Premium
   billing (subscription screen exists; billing is not connected).
3. iOS: Apple Developer Program fee + App Store deployment
   (Android-only until then; iOS launch screen already branded).
4. Supabase/Gemini free-tier limits are fine for testing; a
   public user base may need paid tiers later.
