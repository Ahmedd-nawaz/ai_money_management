# Phase 14 — Ahmed's list: khata confirm, back, Urdu, splash, skeleton, zakat AI, menu, audit

## One dashboard step (free): migration 14

Supabase Dashboard → SQL Editor → paste
`supabase/apply_migration_14.sql` → Run. Idempotent. Adds
`user_preferences.language` and `khata_commitments.snoozed_until`.
Until applied, language/snooze stay on the device (upserts retry
without those columns) and sync after. Core sync never breaks.
Note: the Gemini-key server proxy proposed as "Phase 14" earlier
is **not** in this zip — Ahmed's list came first; proxy remains
deferred and is still required before public release/sharing
builds (key is embedded in client builds).

## 1. Upcoming dene/lene: Mark paid ab khatam, date par confirm

Root cause found: Phase 13 records emitted sync changes, but the
sync coordinator never queued them (`recordIds`/`deletedRecords`
were ignored), so Mark paid was not dirty, the cloud's
still-pending row won the next merge, and the Upcoming entry came
back. Fixed in the coordinator (queue + tombstones + guest claim
+ pending count), with a tap-path + sync round-trip test.

Due-date flow: on/after the due date, app open shows
"Asim ko PKR 1,000 de diye?" — **Haan, de diye** creates the khata
entry and ends the commitment; **Abhi nahi** snoozes to tomorrow
(no balance change, reminder asks again); **Cancel commitment**
ends it with Undo. Same confirm from the Home/khata banner and
from tapping the notification. Dismiss/back changes nothing.

## 2. Back button

Drawer open → back closes it. Any tab → back goes Home. Home →
back exits. Pushed screens (khata person, committee detail,
zakat, trash…) pop normally. Sheets/dialogs close first. A dirty
form asks **Save entry / Delete kar dein / Keep editing** — Save
runs that form's own save; a clean form closes silently.

## 3. Language: English / Roman Urdu / اردو

Research: Pakistan literacy ~60.65% (2023 census), Urdu mother
tongue ~9.25% but widely understood; Roman Urdu is how most
users type online (~70–80% in a 2026 undergraduate study);
JazzCash/Easypaisa offer English+Urdu, Easypaisa assistant also
Roman Urdu. So three modes, user-changeable in
Profile → Preferences → Language, persisted + synced
(migration 14). Urdu script = full RTL + bundled Noto Nastaliq
Urdu (SIL OFL, `assets/fonts/`, works offline), taller nav,
Western digits for money. Roman Urdu stays LTR. AI chat keeps
understanding Roman Urdu in every mode.
Coverage honesty: navigation, Home/Plan headings, menu,
khata/committee/zakat headings, settings and common buttons are
translated; some deep form/auth/privacy copy remains English for
now. Typed string table (`lib/app/strings.dart`) is extensible;
ARB/gen-l10n was rejected because Roman Urdu is not a framework
locale (Locale('ur') would force RTL on Latin text).

## 4. Splash / icon

The launcher icon was still the default Flutter logo — that is
what Ahmed saw. Now: branded teal coin icon (adaptive icon +
all legacy densities + iOS sizes), Android 12 splash API
(`values-v31`/`values-night-v31`, app background + icon), legacy
`launch_background` uses the same icon, iOS LaunchScreen shows
icon + "AI Money Management", and the Flutter loading screen
shows icon, app name, tagline and loader for at least ~900ms.
Cold-start test on the phone; if the old icon persists, uninstall
and reinstall once (Android caches launcher icons).

## 5. Skeleton loading

Shimmer skeletons while data actually loads (Home, Activity,
Plan, Insights, Profile and menu screens during the first sync
pull when nothing is loaded yet, plus AI chat history),
respecting reduced-motion. A truly empty
screen shows its honest empty state with an action after loading
— skeleton forever would pretend data is coming.

## 6. AI zakat guided

Chat: "zakat kitni banti hai" → AI states app money (cash, bank,
khata lene/dene), asks gold (gram/tola + karat), then silver,
then today's rate, explaining: Pakistan rate is announced daily
per tola by the All Pakistan Sarafa Gems & Jewellers Association
(news reports "gold rate per tola"; local sarafa bazaar/sunar
confirms; board can differ slightly), 1 tola = 11.6638g,
22K = 24K × 22/24, making charges excluded. The AI never invents
a live rate — no free authoritative API exists (checked:
SarafaRate JSON is unofficial/no SLA; Gold-API is USD spot, not
the Pakistan sarafa rate). User's rate + date are shown in the
result; calculation saves to zakat history with Undo; disclaimer
(calculator, not fatwa; haul; confirm with a scholar) included.
Works on-device and with Gemini (prompt updated the same way).
Menu → Zakat calculator screen also explains per-tola → per-gram.

## 7. Hamburger menu

☰ on every tab (Home header + tab AppBars): Udhar Khata,
Committee/BC, Zakat Calculator, Trash, Settings. Plan now only:
Budgets, Savings goals, Bills and recurring, Cash flow.

## 8. Design audit

`docs/DESIGN_AUDIT_PHASE14.md` — 11 findings, fixable ones
implemented (back, dirty-form dialog, splash/icon, menu IA,
Nastaliq metrics, RTL chevrons/directional padding, skeletons,
due confirm), deferred listed honestly.

## Live-test checklist (Ahmed)

1. Migration 14 paste in Supabase SQL Editor → Run (no error).
2. Upcoming entry par Mark paid → entry khatam, sync/relogin ke
   baad wapas na aaye, balance ek dafa hi ghate.
3. Due date aaj/kal wali entry: app kholein → "de diye?" confirm
   aaye. Abhi nahi → balance na badle, kal phir poochhe.
   Haan → entry ban jaye.
4. Back: Plan/Activity/Profile se back → Home. Menu khula ho to
   back → menu band. Khata person se back → khata list. Form
   mein kuch likh kar back → Save entry / Delete / Keep editing.
5. Profile → Language: Roman Urdu, phir اردو — nav/headings
   badlein, Urdu mein screen right-to-left ho, paisay ke number
   waisay hi parhe jayein.
6. App band karke kholein: apna icon + "AI Money Management" +
   loader aaye, Flutter logo nahi. (Purana icon rahe to ek dafa
   uninstall/reinstall.)
7. Menu ☰: Udhar Khata, Committee/BC, Zakat Calculator wahan
   hon; Plan mein sirf Budgets, Savings goals, Bills, Cash flow.
8. AI chat: "zakat kitni banti hai" → sona/chandi poochhe, rate
   samjhaye, hisaab karke save kare. Rate khud likhna hoga.
9. Sync now + relogin: language, committee, zakat, khata
   upcoming sab wapas aayein.

Nothing paid in this phase. No secrets in code or zip.
