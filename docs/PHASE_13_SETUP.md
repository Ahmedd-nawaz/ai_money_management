# Phase 13 — Future khata obligations, Committee/BC, Zakat, Trash

## One dashboard step (free): migration 13

Supabase Dashboard → SQL Editor → paste
`supabase/apply_migration_13.sql` (same as
`supabase/migrations/20261227000013_phase13.sql`) → Run.
Idempotent (safe twice). It creates `khata_commitments`,
`committees`, `committee_payments`, `zakat_records` (RLS
owner-only, soft delete) and `user_preferences.notify_committee`.
Until applied the app still works: commitment/committee/zakat
data stays safely on the device, core sync continues, and the
data syncs automatically after the migration lands. Profile →
Cloud sync will say "committee/zakat sync needs migration 13".

If you use account deletion, also redeploy the Edge Function so
it deletes the new tables:
`supabase functions deploy delete-account` (the function skips
missing tables, so order does not matter).

## The Asim bug — fixed

Phase 12: "30 dec ko asim ko 1000 dene hain" was added as
**Repaid PKR 1,000** and the balance dropped at once. Wrong.

Phase 13: a future date + "dene hain / dena hai / wapas karne
hain" is a **scheduled payable commitment**:

- Confirmation: "Note kar liya dost, 30 Dec ko Asim ko PKR 1,000
  dene hain, yaad dila dunga. Abhi balance wahi hai: PKR 2,500
  dene hain."
- No khata entry, no transaction, **balance unchanged** until paid.
- Shown in Asim's khata detail under "Upcoming (dene / lene
  hain)" and as an Upcoming line in the Plan → Udhar Khata list.
- Reminder notification the day before + on the due day (9am),
  daily nag if overdue.
- **Mark paid** (person detail → ⋮ → "Mark paid (de diye)")
  creates the real repayment entry + linked transaction then,
  and only then the balance drops (2,500 → 1,500).
- Cancel/Delete with Undo. If there is no existing balance it is
  still a scheduled payable, shown separately from current dene.
- "30 dec ko asim se 1000 lene hain" = scheduled receivable.
- Past tense stays instant: "asim ko 1000 de diye" = repaid now.
- "Asim se 1000 liye thay, 30 dec ko wapas karne hain" = money
  already taken, so a borrowed entry with that due date.
- The guard exists in three places: local parser, Gemini
  prompt/schema (`commitment_pay`/`commitment_receive`), and a
  decode guard that overrides Gemini if it ever answers
  repaid/borrowed for a future-obligation sentence.

## Committee / BC tracker (Plan tab)

- Create: name, total banday, monthly qist, start month, payment
  day, meri bari (month number), organizer (optional).
  Duration = banday months; pot = banday × qist.
- List shows next qist due, paid count, bari countdown, pot.
- Detail: monthly schedule, "Qist de di" per month (linked
  transaction, account balance moves), "Pot mil gaya" in your
  turn month, total paid/remaining, overdue highlighted,
  edit/delete (Undo + 30-day Trash).
- Reporting decision: qist and pot are **savings-like** — they
  use the `Committee` category and are excluded from
  income/spending reports, exactly like udhar principal. They
  are not earnings and not kharcha; only the balance moves.
- Notifications: qist day-before + due day, bari day-before +
  due day (Profile → Notifications → Committee qist reminders).
- AI chat: "committee shuru ki hai 10 banday hain har mahine
  5000 meri bari 6th month hai" creates it; "committee ki qist
  de di" marks the next qist paid. Confirmation card + Undo.

Committee background (research): a committee/BC is a rotating
savings pool — everyone pays the same instalment monthly, one
member takes the whole pot each month, until everyone has had
it once; pot = members × instalment and there is no
interest/profit in a plain committee
(oraan.com/blog/what-is-a-committee-bc-kameti,
theinvestpakistan.com/free-tools/committee-calculator).
Turn order is usually by draw (parchi), need-based agreement,
or bidding; swapping turns is common. It is trust-based with no
formal protection — keep the organizer's record and transfer
receipts. Zakat note: instalments paid in before your payout
are a receivable (zakatable); after payout, remaining
instalments owed are a debt.

## Zakat calculator (Plan tab)

- Inputs: cash, bank/wallet (prefilled from accounts), gold
  grams + rate/gram, silver grams + rate/gram, business
  inventory, receivables (prefilled from khata lene), investments,
  debts (prefilled from khata dene). Rates are **manual** — the
  app never invents a live gold/silver price.
- Nisab basis choice: silver **612.36g** (52.5 tola, default —
  Hanafi practice for cash/mixed wealth) or gold **87.48g**
  (7.5 tola). Nisab in rupees = weight × your rate per gram.
- Zakat = **2.5% of the whole net** zakatable wealth when net
  ≥ nisab, after deducting debts due. Below nisab: no zakat.
- Save calculation (history list), zakat anniversary date
  picker with reminder notification (day before + day).
- AI chat: "zakat kitni banti hai" answers from your saved
  calculation / accounts / khata, with the disclaimer.
- **Disclaimer:** this is a calculator only, not a fatwa.
  Zakat is due when wealth stays at/above nisab for one full
  lunar year (haul). Personal-use items (home, car, furniture)
  are excluded. Worn gold/silver jewellery is zakatable in
  Hanafi fiqh; other madhab exempt customary worn jewellery —
  confirm with a qualified scholar of your madhab.
  (Sources: deencalc.com/nisab; sitpanda.com/finance/zakat-calculator;
  myzakattool.com/madhab-comparison; mizaan.ca/blog/is-gold-jewellery-subject-to-zakat.
  Note: the Pakistan government nisab notified for bank
  deduction at source is not the personal nisab and is not
  hard-coded here.)

## 30-day Trash (the "waghera" item)

Profile → Trash (30 days): deleted transactions, khata entries,
budgets, goals, bills and committees can be restored within
30 days, then they are cleaned up automatically. Sync deletes
still propagate; restoring re-adds the same record.
Deferred from the research free list: salary-day month start,
CSV/PDF import, Urdu-script UI toggle, WhatsApp khata share,
Gemini Edge Function proxy (needed before public release).

## Live-test checklist (Ahmed)

1. Migration 13 paste in Supabase SQL Editor → Run (no error).
2. Asim scenario: with Asim 2,500 dene, AI chat mein likhein
   "30 dec ko asim ko 1000 dene hain" → confirmation "Note kar
   liya dost…", balance still 2,500, Plan → Udhar Khata →
   Asim → Upcoming mein 30 Dec 1,000 dene hain. Mark paid →
   balance 1,500. (Undo card bhi check karein.)
3. "30 dec ko asim se 1000 lene hain" → scheduled receivable,
   balance unchanged.
4. Committee: AI chat "committee shuru ki hai 10 banday hain
   har mahine 5000 meri bari 6th month hai" → Plan → Committee
   mein pot 50,000, bari month 6. Detail mein "Qist de di",
   phir chat "committee ki qist de di" → 2/10 qistein.
   "Pot mil gaya" balance mein +50,000, income report mein nahi.
5. Zakat: Plan → Zakat calculator → chandi rate likhein
   (e.g. 300/gram), cash/bank/khata prefill check karein,
   nisab aur 2.5% result, Save, anniversary date set karein.
   Chat: "zakat kitni banti hai".
6. Notifications: qist/commitment due kal par rakh kar check
   karein ke reminder schedule hota hai (permission allow).
7. Trash: aik transaction delete karein → Profile → Trash →
   Restore.
8. Sync: sign in, Sync now — commitment/committee/zakat cloud
   par jayein, doosri device/login par wapas aayein.

Nothing paid in this phase. No secrets in code or zip.
