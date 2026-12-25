# Phase 1 setup — your manual steps (Ahmed)

Phase 1 is account setup only. Phase 2 (database schema + security rules
+ seed categories) is already written as SQL migrations in `supabase/` —
your job in this phase is to create the Supabase **dev** project and apply
them. No app code changes, nothing to buy, and the app keeps working in
guest/manual mode throughout.

**Golden rules**

- Never paste any key or password into chat with Muse, GitHub, or a
  screenshot. Muse never needs your secrets — only yes/no answers at the
  end of this file.
- The **service-role / secret key** must never go in the Flutter app or
  git. You don't need it at all in this phase; leave it in the dashboard.
- Prices are not decided yet, and nothing in this phase sets or needs a
  price.

**Costs:** Supabase, Cloudflare, Resend, and RevenueCat all have free
tiers that cover this building stage (the backend plan, chapter 9, has the
structure). Free Supabase projects pause when inactive and have no
production backups, which is fine for dev. Verify current limits/pricing
on each provider's official pricing page before ever upgrading — plans
change, and no purchase is needed now.

---

## Step 1 — Create a Supabase account and the DEV project

1. Go to [supabase.com](https://supabase.com) and sign up (GitHub sign-in
   is fine). Turn on **two-factor authentication** for the account.
2. Create a **new project**. Name it something clearly non-production,
   e.g. `ai-money-management-dev`.
   - **Only the dev project for now.** Staging and production are separate
     projects created later (backend plan, chapter 8) — creating all
     three today just adds confusion and cost risk.
3. **Region:** pick the region closest to where your users will mostly be
   (for Pakistan-based users that is usually a nearby Asia region such as
   Singapore or Mumbai if offered). Closer region = lower latency. The
   region cannot be changed later without recreating the project, so
   choose deliberately; for a dev project it is not critical.
4. **Database password:** when asked, generate a long random password and
   save it in your **password manager** immediately. It is shown once.
   You will rarely need it (dashboard/CLI logins cover most work), but
   losing it is painful. Never send it to Muse or commit it anywhere.
5. Wait for the project to finish provisioning (a few minutes).

## Step 2 — Find the Project URL and anon/publishable key

1. In the dashboard, open your dev project → **Project Settings → API**
   (labels may vary slightly; look for "API Keys" / "Data API").
2. Note two values:
   - **Project URL** — looks like `https://<project-ref>.supabase.co`
   - **anon / publishable key** — the public client key. It is safe in the
     app *because* Row Level Security is enabled on every table.
3. On your own computer, in the project folder, copy `.env.example` to
   `.env` and fill in `SUPABASE_URL` and `SUPABASE_ANON_KEY` there.
   `.env` is git-ignored (`.gitignore` covers `.env` and `.env.*` except
   `.env.example`), so it will not be committed. Double-check with
   `git status` that `.env` is not listed before any commit.
4. You will also see a **service-role / secret key** on that page. Do
   **not** copy it into `.env`, the app, git, or chat. It bypasses all
   security rules and is only for server-side code in later phases.
5. Nothing in the app reads `.env` yet — this is just putting the values
   in their future home. Guest/manual mode is unaffected.

## Step 3 — Apply the Phase 2 migrations

Full detail is in [`supabase/README.md`](../supabase/README.md). Short
version, pick one:

- **Dashboard (simplest first time):** dashboard → **SQL Editor**. Run
  each file in `supabase/migrations/` **in order, 01 → 07**, one at a
  time, confirming each succeeds before the next. Don't re-run 01–06 if
  they already succeeded; 07 (seed) is safe to re-run.
- **Supabase CLI (better long-term):** install the CLI, then from the
  project root run `supabase link --project-ref <your-project-ref>` and
  `supabase db push`.

Then verify in **Table Editor**: you should see 19 tables, `categories`
should contain 14 system rows, and `subscription_plans` 3 rows
(free / premium_monthly / premium_annual, no prices). The two-user RLS
test in `supabase/README.md` is the real proof of isolation — it becomes
easy once auth is wired in Phase 3, and should be run before any real
user data exists.

If a migration errors: stop, copy the **error message only** (no keys) to
Muse, and don't try to hand-fix tables in the dashboard — schema changes
go through new migrations so dev/staging/prod stay identical.

## Step 4 — Auth settings: later (Phase 3), not now

Do **not** configure these yet; listed so you know what's coming:

- Email + password with email confirmation (needs Resend SMTP, Step 6).
- Google sign-in (needs a Google Cloud project + OAuth clients).
- Phone OTP **last, if ever** — it needs a paid SMS provider and is the
  only login method with per-login cost (backend plan, chapter 3.3).

The migrations already include the profile auto-creation trigger, so
Phase 3 is configuration + app wiring, not schema work.

## Step 5 — Cloudflare / domain: optional now

- A domain is **not required** for Phase 1/2. Supabase works on its own
  `*.supabase.co` URL.
- A domain becomes useful for: sending auth email from your own address
  (Resend, Step 6), a marketing/privacy-policy website, and app deep
  links. When you're ready, buying the domain at Cloudflare Registrar (or
  connecting an existing one) with auto-renew + registrar lock, and using
  Cloudflare for DNS, is the plan (backend plan, chapter 6).
- One rule for later: **do not proxy the Supabase API through
  Cloudflare.** Supabase relies on its own auth + RLS; mail DNS records
  stay DNS-only (grey cloud).

## Step 6 — Resend and RevenueCat: later phases

- **Resend** (transactional email) is Phase 4-ish: it needs the domain
  from Step 5, DNS records, and Supabase SMTP settings. No account needed
  now.
- **RevenueCat** (subscriptions) is later still: it needs App Store /
  Google Play developer accounts and store products, and final Premium
  pricing decisions from you. No account or purchase needed now, and the
  app's Premium prices stay "to be announced" until then.

## What to report back to Muse

Only non-secret facts — never keys, passwords, or the project URL's
secret parts:

- [ ] Supabase account created, 2FA on: yes / no
- [ ] Dev project created: yes / no — and which **region** you chose
- [ ] Database password saved in password manager: yes / no
- [ ] `.env` created locally with URL + anon key (values not shared):
      yes / no
- [ ] Migrations 01–07 applied: yes / no — if no, which file and the
      error message text
- [ ] Table Editor shows 19 tables, 14 categories, 3 plans: yes / no
- [ ] Domain decision: buy now / later / already own one (name optional)

With those answers, the next step is Phase 3 (auth wiring) whenever
you're ready — the app remains fully usable in guest/manual mode until
then.
