# Phase 10 fixes — recovery + setup

Ahmed reported four issues on 2026-12-27. This guide is the
order to apply things so no data is lost.

## 1. Data did not come back after "Delete data on this device"

**Root cause (our bug):** the local wipe emitted deletions, and
sync pushed them to the cloud as soft deletes
(`deleted_at`/`archived_at`). The cloud rows still exist — they
are marked deleted. Ahmed confirmed: transactions total 9,
alive 0, deleted 9.

**Do not open/sync the old app build until the restore below is
done and the fixed zip is installed.** The fixed app clears the
sync queue on wipe and can never re-tombstone restored rows
(restore also bumps `updated_at`, so any stale tombstone loses).

### Step A — check counts (Supabase → SQL Editor)

Replace `YOUR-USER-ID` with your user id from
Authentication → Users (or drop the `where` lines if you are the
only user):

```sql
select 'accounts' as tbl, count(*) as total,
  count(*) filter (where archived_at is null) as alive,
  count(*) filter (where archived_at is not null) as deleted
from public.accounts where user_id = 'YOUR-USER-ID'
union all
select 'transactions', count(*),
  count(*) filter (where deleted_at is null),
  count(*) filter (where deleted_at is not null)
from public.transactions where user_id = 'YOUR-USER-ID'
union all
select 'budgets', count(*),
  count(*) filter (where deleted_at is null),
  count(*) filter (where deleted_at is not null)
from public.budgets where user_id = 'YOUR-USER-ID'
union all
select 'goals', count(*),
  count(*) filter (where deleted_at is null),
  count(*) filter (where deleted_at is not null)
from public.goals where user_id = 'YOUR-USER-ID'
union all
select 'bills', count(*),
  count(*) filter (where deleted_at is null),
  count(*) filter (where deleted_at is not null)
from public.bills where user_id = 'YOUR-USER-ID'
union all
select 'khata_people', count(*),
  count(*) filter (where deleted_at is null),
  count(*) filter (where deleted_at is not null)
from public.khata_people where user_id = 'YOUR-USER-ID'
union all
select 'khata_entries', count(*),
  count(*) filter (where deleted_at is null),
  count(*) filter (where deleted_at is not null)
from public.khata_entries where user_id = 'YOUR-USER-ID';
```

(If budgets/goals/bills/khata error with "column does not
exist", migrations 09/10 were never applied — those tables were
never soft-deleted; run the check without those blocks.)

### Step B — restore (only rows the bug deleted)

This un-deletes every soft-deleted row for your user. Only run
it if you have not deliberately deleted records you want gone —
for a dev account right after this bug, restoring all is right:

```sql
update public.accounts
  set archived_at = null
  where user_id = 'YOUR-USER-ID' and archived_at is not null;
update public.transactions
  set deleted_at = null
  where user_id = 'YOUR-USER-ID' and deleted_at is not null;
update public.budgets
  set deleted_at = null
  where user_id = 'YOUR-USER-ID' and deleted_at is not null;
update public.goals
  set deleted_at = null
  where user_id = 'YOUR-USER-ID' and deleted_at is not null;
update public.bills
  set deleted_at = null
  where user_id = 'YOUR-USER-ID' and deleted_at is not null;
update public.khata_people
  set deleted_at = null
  where user_id = 'YOUR-USER-ID' and deleted_at is not null;
update public.khata_entries
  set deleted_at = null
  where user_id = 'YOUR-USER-ID' and deleted_at is not null;
```

Re-run Step A: `deleted` should be 0 everywhere.

### Step C — install the fixed zip, then sync

Extract the fixed zip over your clone, commit, push, run with
the usual `--dart-define` values (full restart). On open/sign-in
the app pulls the restored cloud data back. Profile → Cloud
sync → **Sync now** if needed.

New wipe behavior: signed in, "Delete data on this device"
clears only the device copy and immediately re-downloads from
the cloud; nothing is deleted server-side. Guest wipe is still
permanent (no cloud copy) and the dialog says so.

## 2. Black screen on open

Native splash now uses the app background (`#F5F6F8` light /
`#0B0D0F` dark) with the centered app icon, then a branded
Flutter loading screen (name + spinner) while session/data
restore. No action needed. If Android still shows the old
splash once, that is the OS caching the previous build's launch
theme — force-stop and reopen.

## 3. Change password / Google-only accounts

- Change password now asks for the **current password first**;
  new-password fields appear only after it matches. Wrong old
  password changes nothing.
- If sign-up was with Google only, **Change email** and
  **Change password** are hidden (there is no email/password
  credential). Email sign-up with Google linked later still
  shows both. Connected methods no longer claims email is
  connected for Google-only accounts.

## 4. Delete account failed: "Could not delete your data (khata_entries)"

The function deleted children first already; failing at the
first table means row deletes were rejected (credential/grants),
not FK order. Fixes:

1. Apply **migration 11**
   (`supabase/migrations/20261227000011_delete_account_grants.sql`)
   in the SQL Editor — grants `service_role` select/delete on
   every user-owned table. Idempotent.
2. **Redeploy the function**: Dashboard → Edge Functions →
   `delete-account` → replace the code with the updated
   `supabase/functions/delete-account/index.ts` → keep
   **Verify JWT ON** → Deploy. (Or
   `supabase functions deploy delete-account`.)
   The updated function prefers the legacy service-role key and
   reports the exact table + error code if anything fails
   (42501 = migration 11 not applied).
3. Retry deletion — nothing was deleted by the failed attempt,
   so retrying is safe. Test only on a throwaway account.

Never copy the service-role/secret key into chat, code, or the
app; it stays in the function's environment.

## Checklist

- [ ] Counts check: deleted rows found (Ahmed: transactions 9/9)
- [ ] Restore SQL run; deleted = 0 in every table
- [ ] Fixed zip installed; data back after open / Sync now
- [ ] Wipe again (signed in): data re-downloads, cloud intact
- [ ] Cold open: splash + loading, no black screen (light+dark)
- [ ] Change password: wrong old rejected, correct old unlocks
- [ ] Google-only account: no Change email/password options
- [ ] Migration 11 applied + function redeployed
- [ ] Delete throwaway account succeeds; guest data untouched
