# Phase 0 Notes — Decisions, Stubbed vs Real, Roadmap

Phase 0 builds the Flutter app from scratch as a local-first product
that reproduces the approved Muse Space UI/functionality/design
system. Backend providers are deliberately **not** connected yet; this
document records what is real, what is stubbed, and how later phases
plug in. It aligns with the production backend & deployment plan
(Supabase + Resend + Cloudflare + RevenueCat hybrid).

## Architecture decisions

- **State:** Riverpod (`NotifierProvider<AppDataController, AppData>`).
  One immutable-ish `AppData` document holds accounts, transactions,
  budgets, goals, bills, and settings.
- **Persistence:** the whole document is JSON-encoded into
  `shared_preferences` (`app_data_v1`). Corrupt data falls back to a
  clean first-run state instead of crashing. Later phases replace this
  with Supabase repositories; the controller API stays the same.
- **Money:** integer minor units everywhere. No doubles for money.
- **Calculations:** all financial rules live in
  `lib/core/calculations.dart` (pure Dart, no Flutter imports) and are
  unit-tested against hand-computed figures:
  - Only posted transactions affect balances/reports.
  - Transfers between own accounts are never spending.
  - Refunds reduce spending in their period/category.
  - Total balance = starting balance + included accounts.
  - Available-to-spend = balance − confirmed bills due in 30 days
    − savings-goal pace − safety buffer, with a visible breakdown.
  - Cash-flow projection is always labeled an estimate.
- **Charts:** custom-painted (grouped bars, donut, trend line). No
  chart dependency. Every chart is paired with labels/text summary.
- **Dependencies:** only `flutter_riverpod`, `shared_preferences`,
  `intl` (plus template defaults). `pubspec.lock` is committed.
- **Design tokens:** centralized in `lib/app/theme.dart` using Ahmed's
  exact light/dark palettes. Appearance (System/Light/Dark) persists
  in settings.
- **Navigation acceptance:** bottom bar contains exactly five
  destinations (Home, Activity, Plan, Insights, Profile); the Add
  Transaction **+** is a separate bottom-right FAB just above the
  bar (moved from center on 2026-12-25 after Ahmed's first device
  run showed it covering Plan), verified by widget test
  (`test/widget_test.dart` counts five tappable nav items, asserts
  the FAB's bottom-right position, and opens the Add sheet from it).
- **Design/performance audit (2026-12-25):** see
  `docs/DESIGN_AUDIT.md` — Home hierarchy (one hero card), accent
  discipline, contrast measurements, 48dp targets, lazy tab stack
  with preserved state, narrow Riverpod watches, chart repaint
  fixes, debounced persistence. Debug builds feel slow by nature;
  judge smoothness with `flutter run --profile` or a release build.

## Real vs stubbed

| Area | Phase 0 status |
| --- | --- |
| Transactions, budgets, goals, bills, accounts | Real, persisted locally |
| Reports (weekly/monthly/yearly), insights | Real, from recorded data |
| AI assistant + quick-add | Real deterministic on-device engine; no external AI key |
| CSV export | Real CSV generation, copy-to-clipboard (no native share yet) |
| Google / phone OTP / email auth | Screens + flows built; providers **not connected**, honest states, passwords never stored |
| Bank linking / sync | Not present; manual accounts only, labeled as manual |
| Premium subscription | Plan comparison built; prices are placeholders; billing **not connected** |
| Push notifications | Preferences saved; delivery **not connected** |
| Cloud backup / multi-device | Not present until Supabase phase |

Service boundaries ready for later phases:

- `lib/features/auth/auth_service.dart` — `AuthService` interface;
  Phase 0 implementation is `NotConnectedAuthService`.
- `lib/features/subscription/subscription_service.dart` —
  `SubscriptionService` interface; RevenueCat implementation later,
  entitlements verified server-side (webhook → Supabase), never by a
  local flag alone.
- `lib/features/insights/ai_assistant_service.dart` —
  `AiAssistantService` interface; local deterministic engine now,
  backend AI later (keys stay server-side).
- `lib/app/config/app_config.dart` — central plan placeholders and
  provider feature flags (all off in Phase 0).
- `.env.example` — future variable names as placeholders only.

## Verification performed for Phase 0

- Requires Flutter 3.50.x / Dart 3.14.x; verified with
  Flutter 3.50.4 / Dart 3.14.4 (pub get, analyze, and all tests).
- `flutter analyze` — clean, no issues.
- `flutter test` — all tests pass: hand-computed calculation tests
  (balance 85,000 scenario, available-to-spend 70,000, refunds,
  transfers, pending, budgets, goal pace, cash-flow, quick-add, AI
  figures, CSV) and widget tests (exactly-5 navigation, separate
  FAB opens Add sheet, tab switching, Add Expense/Income entry points).
- Android/iOS device builds were **not** verified in the build
  environment (no Android SDK/Xcode there). First run on Ahmed's
  machine: `flutter pub get`, then `flutter run` on an
  emulator/simulator/device; report any platform build errors back.

## Roadmap (summary, per backend plan)

1. **Phase 0 (this):** local-first Flutter foundation + GitHub repo.
2. **Supabase foundation:** project, schema + migrations, RLS
   policies with cross-user tests, profiles linked to auth users.
3. **Auth:** email/password + verification via Resend SMTP, Google
   sign-in (Android/iOS OAuth, deep links, account linking), then
   phone OTP last (SMS provider comparison in the plan).
4. **Data sync:** repositories replace local JSON; guest data merge on
   first sign-in; offline behavior preserved.
5. **Cloudflare:** domain/DNS, Resend DKIM/SPF/DMARC records, SSL,
   security settings; Workers/R2 only if a concrete need appears.
6. **RevenueCat:** store products, purchase/restore, webhook →
   Edge Function → entitlement records, server-side Premium gating,
   approved final pricing (no placeholder prices in production).
7. **Hardening & launch:** backups/restore tests, monitoring, CI/CD,
   privacy policy, store listings, Play/App Store release checklists.

Nothing in later phases requires purchasing services or sharing
secret keys in chat; dashboard steps and ownership (Ahmed manual vs
coding agent) are itemized in the backend plan PDF.
