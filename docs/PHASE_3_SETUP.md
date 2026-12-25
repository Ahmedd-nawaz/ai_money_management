# Phase 3 Setup — Email Auth + Resend (Ahmed's manual steps)

Phase 3 code is done: the app has real Supabase email/password auth
(sign up, verification email + resend, sign in/out, session restore,
forgot/reset via deep link, change email, change password) that
activates only when you supply your Supabase URL + anon/publishable
key at build time. Without them the app stays in honest guest mode.

What only you can do: dashboard settings, Resend/domain setup, and
the live end-to-end test. **Never paste any key, token, or password
in chat or commit it to GitHub.** Keys live in dashboards, your
password manager, and your local run command only.

Prerequisites: Supabase dev project created (Phase 1) and migrations
applied (Phase 2, `supabase/migrations/`). If migrations are not
applied yet, auth still works; the profile row fill-in simply no-ops.

**Sign-up requirements (added 2026-12-25):** name is required, every
password field has a show/hide eye icon, and sign-up asks for date of
birth with an **18+ age gate** — the standard minimum for finance /
payment apps. Be clear-eyed about what this is: a *self-declared* date
of birth is an age gate, not identity/KYC verification. Real ID
checks would only come with regulated features (money movement,
lending, cards) in a later phase. Date of birth is sensitive: it is
stored only on the user's own profile row (owner-only RLS), used only
for age eligibility, never shown publicly, never logged, and included
in account export/deletion scope (Phase 8). Existing accounts and
guest mode are unaffected — nobody is locked out for having no date
of birth on file.

**Apply migration 08** (`20261225000008_date_of_birth_age_gate.sql`)
after 01–07: paste it into Dashboard → **SQL Editor** and run, or
`supabase db push` once the CLI is linked. It adds
`profiles.date_of_birth`, a trigger rejecting under-18/future/
implausible values server-side, and carries name + date of birth from
sign-up into the profile. Safe to re-run. (Auth works before you
apply it; the app then simply cannot store date of birth yet.)

---

## A. Supabase dashboard — Auth settings

Dashboard → your project → **Authentication**:

1. **Providers → Email**: enabled. Turn **Confirm email ON** (users
   must verify before first sign-in — the app is built for this).
2. **Password policy** (Providers → Email / Auth settings): minimum
   length **8** or higher; enable leaked-password protection if your
   plan offers it.
3. **URL Configuration**:
   - **Site URL**: your future website if you have one; until then
     leave the default. (Auth emails use the redirect below.)
   - **Redirect URLs** — add exactly:
     ```
     com.ahmed.aimoneymanagement://login-callback
     ```
     This is the app deep link (Android intent filter + iOS URL
     scheme are already in the code). Verification, reset, and
     change-email links redirect here and open the app.
4. **Rate limits** (Auth settings): note the email send limit. With
   custom SMTP (step C) you can raise it; keep it modest while
   testing to avoid spam flags.

## B. Resend + domain (needs a domain you own)

Auth email must come from your own domain in production. Prefer a
subdomain such as `mail.yourdomain.com` to protect the root domain's
reputation.

1. Create a Resend account, enable 2FA.
2. Resend → **Domains → Add domain**: `mail.yourdomain.com`.
3. Resend shows DNS records (DKIM TXT, SPF-related TXT/MX or CNAME).
   Add **exactly those records** in Cloudflare DNS for the domain.
   Mail records must be **DNS-only (grey cloud)**, never proxied.
4. Add a DMARC TXT record at `_dmarc.yourdomain.com` starting with:
   ```
   v=DMARC1; p=none; rua=mailto:you@yourdomain.com
   ```
   (`p=none` = monitor first; tighten later.)
5. Wait until Resend shows the domain **Verified**.
6. Resend → **API Keys**: create a **sending-only** key. Store it in
   your password manager. It goes only into Supabase SMTP settings
   (step C) — never into the app, git, or chat.

**No domain yet?** You can still test Phase 3 end-to-end with
Supabase's built-in email service, with limits: very low send rate,
emails only to project team members on some plans, generic sender,
and (on Free projects created after 2026-06-03) email templates
cannot be customized until custom SMTP is set. Treat built-in email
as dev-testing only; custom SMTP via Resend is required before real
users.

## C. Supabase SMTP → Resend

Dashboard → **Authentication → Emails → SMTP Settings** (labels may
vary slightly):

- Enable custom SMTP.
- Host: `smtp.resend.com`
- Port: `465` (SSL) — or `587` (STARTTLS) if 465 is blocked.
- Username: `resend`
- Password: your Resend sending API key.
- Sender email: `no-reply@mail.yourdomain.com`
- Sender name: `AI Money Management`
- Save, then raise the auth email rate limit a little if needed for
  testing (keep it sane).

## D. Email templates

Templates are in `supabase/templates/`. Dashboard →
**Authentication → Emails → Templates**; paste each file's HTML into
the matching template and set the subject:

| File | Dashboard template | Suggested subject |
| --- | --- | --- |
| `confirm_signup.html` | Confirm sign up | Confirm your email — AI Money Management |
| `reset_password.html` | Reset password | Reset your password — AI Money Management |
| `change_email.html` | Change email address | Confirm your new email — AI Money Management |
| `magic_link.html` | Magic link or OTP | Your sign-in link — AI Money Management |
| `invite_user.html` | Invite user | You are invited to AI Money Management |

They use Supabase variables `{{ .ConfirmationURL }}`,
`{{ .OldEmail }}`, `{{ .NewEmail }}` — do not rename them. Plain-text
fallback: Supabase sends the HTML you provide; the templates include
a visible copy-paste link, which is the fallback if the button is
blocked. No financial data ever goes in auth email.

## E. Run the app with your keys (local only)

Get values from Dashboard → **Project Settings → API**: Project URL
and the **anon / publishable** key. (The service-role/secret key
must never be in the app.)

PowerShell, from the project folder:

```powershell
flutter pub get
flutter run --profile `
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT-REF.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-OR-PUBLISHABLE-KEY
```

Or use the VS Code launch config
"AI Money Management + Supabase…" in `.vscode/launch.json` — replace
the placeholders **locally** and do not commit real values. If the
values are missing or wrong, the app simply runs in guest mode.

> **"Email sign-up not connected yet"?** That message means the
> *build* has no valid Supabase config — dashboard settings alone do
> not connect the app. The run command must include **both**
> `--dart-define` values above with your **real** Project URL and
> anon/publishable key: placeholders (`YOUR-PROJECT-REF…`,
> `YOUR-ANON…`) are deliberately rejected, as are `http://` URLs and
> secret/service-role keys. Changing the defines requires a **full
> restart** of the app (`flutter run` again) — hot reload/restart
> cannot pick up new `--dart-define` values. If you use the VS Code
> launch config, replace its placeholders locally first (and never
> commit the real values).

## F. End-to-end test checklist (Phase 3 exit criteria)

On your phone, with the configured build:

- [ ] Create account (name + date of birth 18+ + email + password)
      → "Verify your email" screen appears. Empty name and missing /
      under-18 date of birth are blocked with clear messages; the eye
      icon shows/hides each password.
- [ ] Verification email arrives (check spam) from your sender.
- [ ] Tapping the link opens the app (not just a browser).
- [ ] Log in with the verified account → Profile shows your email
      and "Email verified".
- [ ] Kill and reopen the app → still signed in (session restore).
- [ ] Sign out → back to Guest mode; local data still there.
- [ ] Wrong password → calm generic error (no hint whether the
      account exists).
- [ ] Forgot password → reset email → link opens app →
      set-new-password screen → log in with the new password.
- [ ] Change email → confirmation arrives at the **new** address →
      confirm → Profile shows the new email.
- [ ] Change password while signed in → works, or asks you to sign
      in again first (both are acceptable; note which).
- [ ] Resend verification respects the 60s cooldown.
- [ ] Guest mode still fully works with no account.

Report back only non-secret results: which boxes passed, any error
message text, and whether email landed in inbox or spam. Never send
keys, tokens, passwords, or reset links.

## Troubleshooting

- **App shows "Email sign-up/sign-in not connected yet"** (most
  common): the build was run without the `--dart-define` values, or
  with placeholders still in them. Dashboard settings do not connect
  the app by themselves. Stop the app and re-run step E with **both**
  defines and your real Project URL + anon/publishable key — a full
  restart is required, hot reload will not pick up new defines. Using
  VS Code? Replace the placeholders in the "AI Money Management +
  Supabase…" launch config locally (never commit real values) and
  launch with that config. Secret/service-role keys are rejected on
  purpose; use the anon/publishable key.
- **Sign-up fails although internet is fine**: run a **debug**
  build (`flutter run` with both defines, not `--profile`) and read
  the terminal line starting `[auth] signUpWithEmail failed:
  code=...` — the code names the real cause. Most likely, in order:
  `email_address_not_authorized` (built-in email only sends to
  Supabase organization team members until custom SMTP — test with
  a team email), `captcha_failed` (CAPTCHA protection enabled in
  dashboard but the app has no CAPTCHA widget yet — turn it off for
  now), `signup_disabled` / `email_provider_disabled` (enable in
  Authentication settings), 401 Invalid API key (URL and
  anon/publishable key must come from the same project). Note: a
  Redirect URL missing from the allow-list does **not** fail
  sign-up; Supabase silently falls back to the Site URL, so the
  email link just opens the wrong place.
- **Email never arrives**: check spam; confirm SMTP settings saved;
  check Resend dashboard → Emails for bounces; built-in email limits
  (step B) if you skipped Resend.
- **Link opens browser, not app**: redirect URL in dashboard must be
  exactly `com.ahmed.aimoneymanagement://login-callback`; reinstall
  the app so Android/iOS registers the scheme; open the link on the
  phone with the app installed.
- **"Redirect URL not allowed"**: the allow-list entry is missing or
  has a typo/trailing slash.
- **Link expired / already used**: request a fresh email and use the
  newest link; mail scanners sometimes prefetch links — if this
  bites, tell me and we will look at token-hash confirmation.
- **Rate limited**: wait a few minutes; raise the limit in Auth
  settings only with custom SMTP.
- **`supabase link` privileges error**: unrelated to the app; the app
  needs only URL + anon key. Migrations can also be pasted into the
  dashboard SQL Editor in order 01→08.
