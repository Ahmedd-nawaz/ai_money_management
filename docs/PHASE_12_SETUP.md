# Phase 12 — AI Plan intents, account presets, notifications, khata due dates

## One dashboard step (free): migration 12

Supabase Dashboard → SQL Editor → paste
`supabase/migrations/20261227000012_phase12.sql` → Run.
Idempotent (safe twice). It adds `accounts.preset`,
`khata_entries.due_at`, `user_preferences.notify_khata`.
Until applied the app still works and syncs — preset/due-date
values stay on the device and sync on the next edit after the
migration lands.

## What changed

1. **AI understands Plan.** "Plan bnao k mujhe aik MacBook leni
   hai jo 10000 ki hai aur meri savings 1000 hain aur target
   date hai 31 dec 2027" now creates a **Savings Goal** (MacBook,
   target 10,000, saved 1,000, 31 Dec 2027) with monthly pace —
   not an expense. Also budgets ("khana ka budget 20000
   monthly") and bills/recurring ("bijli ka bill har mahine 5
   tareekh ko 8000", "kiraya 25000 har month"). Confirmation
   card in chat with Undo. Missing pieces are asked friendly
   and remembered for the next message.
2. **Accounts.** Cash is always ON (cannot delete/disable).
   Add account offers manual presets: Easypaisa, JazzCash,
   Raast, SadaPay, NayaPay, HBL, Meezan, UBL, MCB, Allied,
   Bank Alfalah, Faysal, HabibMetro, Askari, BankIslami,
   Standard Chartered, other. Balance is typed by you —
   **not connected** to any bank/wallet (research:
   docs/RESEARCH_PHASE12.md — no public consumer API exists;
   real linking is Version 2 after SBP open banking).
3. **Notifications ON.** Local reminders: bills (day before +
   due day, 9am), udhar khata due dates (day before + due day),
   budget 80%/100% alerts, goal milestones, quiet hours.
   First reminder asks phone permission; denial is graceful.
   Profile → Notifications toggles control each kind.
4. **Khata due date.** Entry form has a due-date picker; AI
   understands "30 dec ko Ahmed k 1000 dene hain". List/detail
   show "30 Dec ko dene hain", overdue highlighted, reminder
   notification on the day.
5. **Category legend** shows full names with amount + %,
   donut centered — no more "Rent / Edu / Transaction" fragments.
6. **AI personality:** warm, friendly Roman Urdu dost style,
   short replies, encouragement, grounded numbers, disclaimer
   unchanged (not a financial adviser).
7. **Research report:** docs/RESEARCH_PHASE12.md — banks,
   what users want, Pakistani design evidence, remaining work.

## Run

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT-REF.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-OR-PUBLISHABLE-KEY --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR-WEB-CLIENT-ID.apps.googleusercontent.com --dart-define=GEMINI_API_KEY=YOUR-GEMINI-KEY
```

Note: Android compileSdk is now 37 + core library desugaring
(required by flutter_local_notifications 23.2.0). First build
may download SDK 37 components — let it finish.

## Test checklist

- [ ] Migration 12 applied; sync still green
- [ ] Chat: MacBook sentence → goal in Plan, NOT expense; Undo works
- [ ] Chat: "khana ka budget 20000 monthly" → budget
- [ ] Chat: "bijli ka bill har mahine 5 tareekh ko 8000" → bill
- [ ] Chat: "30 dec ko Ahmed k 1000 dene hain" → khata + due date
- [ ] Chat: "salam" → friendly reply
- [ ] Profile: Cash always on, cannot delete; add Easypaisa
      preset account, manual balance, "not connected" copy
- [ ] Bill due tomorrow → permission prompt → reminder scheduled
      (check Profile toggles; notification fires 9am day-before)
- [ ] Khata entry with due date tomorrow → shows in list, reminder set
- [ ] Insights: full category names + % both themes
- [ ] Sign out/in: presets + due dates return (after migration 12)
