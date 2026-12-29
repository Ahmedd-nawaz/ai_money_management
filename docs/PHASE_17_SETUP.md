# Phase 17 setup — Gemini proxy finish line + dialog/language/auth/splash/motion

Phase 17 removes the Gemini key from the app completely. Full AI now
runs through the `gemini-proxy` Supabase Edge Function: the key is a
server secret, the function verifies your sign-in JWT, and each
account gets a daily AI limit (50 calls/day). Guests keep the
on-device parser and see a friendly sign-in prompt — nothing breaks
for them.

**Order matters. Do the steps in this exact order.**

Never paste any key in chat. The Gemini key goes only in your own
terminal (step 2) and Google AI Studio (step 5).

## Step 1 — Migration 17 (daily AI limit table)

1. Supabase Dashboard → SQL Editor → New query.
2. Paste the whole of `supabase/apply_migration_17.sql` and Run.
   It is idempotent (safe to run twice). It creates `ai_usage`
   (user_id, day, count), owner-read RLS, service-role writes, and
   the atomic `increment_ai_usage` RPC the function calls.
3. Expected: "Success. No rows returned."

If you skip this, the function still answers but cannot enforce the
daily limit (it logs the missing table server-side). Apply it first
so the limit is real from day one.

## Step 2 — Set the Gemini secret (your terminal only)

In your own terminal, in the project folder (Supabase CLI logged in
to your project):

```powershell
supabase secrets set GEMINI_API_KEY=<your-new-key>
```

Optional, only if Google moves the free-tier model again (default
is `gemini-3.5-flash-lite`):

```powershell
supabase secrets set GEMINI_MODEL=<model-name>
```

Use a **new** key for the server (see step 5 — the old key was
embedded in old client builds and must be retired).

Dashboard alternative: Supabase Dashboard → Edge Functions →
Secrets → add `GEMINI_API_KEY` (and optionally `GEMINI_MODEL`).

## Step 3 — Deploy the gemini-proxy function (Verify JWT ON)

```powershell
supabase functions deploy gemini-proxy
```

Keep **Verify JWT ON** (the default). The function also re-verifies
the token itself and rejects guests/anon calls with 401.

Dashboard alternative: Edge Functions → Deploy a new function →
name it exactly `gemini-proxy` → paste
`supabase/functions/gemini-proxy/index.ts` → Deploy → confirm
"Verify JWT" is ON in the function settings.

Also redeploy `delete-account` when convenient — it now also
deletes `ai_usage` rows (account deletion still works without the
redeploy; the rows cascade with the auth user).

## Step 4 — Extract, commit, push, run WITHOUT the Gemini define

Extract the Phase 17 zip over your project, commit, push, then run
with only the Supabase/Google defines — **no Gemini define**:

```powershell
flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT-REF.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-OR-PUBLISHABLE-KEY --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR-WEB-CLIENT-ID.apps.googleusercontent.com
```

If your VS Code launch config still has a Gemini dart-define line,
delete that line (the shipped `.vscode/launch.json` no longer has
one).

## Step 5 — Rotate the old Gemini key

The old key was embedded in old client builds (anyone with an old
APK could extract it). Retire it:

1. Google AI Studio → API keys → create a **new** key.
2. Put the new key in the server secret (step 2).
3. Delete the **old** key in AI Studio.
4. Confirm signed-in AI still answers (checklist below). If it
   stops, you deleted the wrong key — create another and repeat
   step 2; nothing in the app needs changing.

## What else changed in Phase 17

- **Dirty-form dialog:** "Save entry / Keep editing / Delete it"
  are now clear stacked full-width buttons (52dp+, destructive
  last and distinct), localized in all three languages, scrollable
  at large text. Root cause was three long labels squeezed into
  one dialog actions row, plus a hardcoded Roman Urdu sentence.
- **Zero language leakage:** English mode is fully English, Urdu
  mode fully Urdu, Roman Urdu fully Roman Urdu — guided zakat,
  errors, notifications, AI confirmations/help/local replies,
  auth, privacy, empty states, tooltips, dialogs, snackbars.
  User-typed text, names, quoted example phrases (e.g.
  "rashid se hazar manga"), and feature names (Udhar Khata,
  Zakat, Committee, nisab, tola) stay as they are. Leakage tests
  guard the dictionary.
- **Login/signup:** centered logo, centered "Welcome back",
  signup tagline "Sign up and start tracking your daily expenses"
  (localized), login tagline localized, keyboard/RTL/dark safe.
  Google button, password eye, and the 18+ DOB gate are unchanged.
- **Splash:** honest platform truth — Android 12+ native splash is
  icon-only by OS design and cannot show a name or spinner. The
  Flutter loading screen right after it now shows logo → app name
  under the logo → tagline in your language → spinning loader
  under the name. iOS launch screen shows the app name under the
  logo (static, no spinner possible there either).
- **Animations:** page transitions (fade + small rise), subtle
  list stagger, animated hero balance, button press scale, AI
  pill phrase rotation, chart draw-in, drawn success check on AI
  confirmation cards, drawer motion. Reduced-motion (system
  animation-off) is respected everywhere. Design/motion guidance
  from the installed skills: `premium_fintech_design`,
  `better_ui`, `thienqo_flutter_ui_nav_i18n_motion`,
  `chunky_design_polish`, `spellbourne_ui_design`,
  `nouman_mobile_uiux`, `flutter_zip_delivery`.

## Checklist (test in this order, report by number)

1. Signed-in AI: sign in, ask the AI a question and add an entry
   by chat — both work with no Gemini define in the run command.
2. Guest prompt: sign out (guest mode), open AI chat — banner says
   entries still add on-device and to sign in for full AI; add an
   entry by chat, it still works on-device.
3. Quota message: (optional, hard to hit at 50/day) the daily
   limit message is friendly and on-device help continues. If the
   function is not deployed yet, the chat says so accurately and
   still helps on-device.
4. Dialog buttons: open a form, type something, press back/X —
   stacked Save entry / Keep editing / Delete it, all easy to
   tap, in your language. Try large font size too.
5. Languages: switch English / Roman Urdu / اردو and walk Home,
   menu, Khata, Committee, Zakat, Profile, AI chat (including
   "zakat kitni banti hai") — no mixed-language leftovers.
6. Auth look: log out — Welcome back centered with logo above it;
   signup shows the tagline; keyboard does not hide the form.
7. Splash: cold-start the app — logo, app name under it, spinner
   under the name (after the brief native icon splash).
8. Animations: page changes, list entrance, AI pill, confirmation
   check feel smooth, not flashy. Turn on reduced motion in
   Android settings — animations settle instantly.

## Remaining paid launch items (not Phase 17)

Domain + Resend/custom SMTP, Google Play Console fee + RevenueCat,
iOS/App Store. Everything in Phase 17 is free-tier.
