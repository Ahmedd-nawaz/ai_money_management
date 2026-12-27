# Phase 12 Research — banks, users, design, and what remains

Researched 27 Dec 2026 for Ahmed. Sources are linked; vendor
claims are labelled as such. Nothing here is invented — where a
source was inaccessible (Reddit direct, Quora quality), that is
said plainly.

## 1. Easypaisa / JazzCash / Pakistani banks — can we link them?

**Short answer: no, not yet — not for free, not self-service.**
There is currently no public consumer API that lets a third-party
app read a user's Easypaisa/JazzCash/bank balance or history.

| Route | Reality | Source |
|---|---|---|
| JazzCash developer API | Merchant payment acceptance (checkout, refunds, status) — not reading a customer's wallet history | https://payments.jazzcash.com.pk/SandboxDocumentation/v4.2/index.html |
| Easypaisa / Easypay | Merchant onboarding (KYC, Store ID/Hash Key, IPN) — confirms payments *to that merchant* only | https://cafeqr.app/blog/easypaisa-merchant-account-for-restaurants |
| SadaPay / NayaPay | No public developer API found (Dec 2026 check); business QR/invoices only | https://dpay.com.pk/blog/nayapay-api-sadapay-business-account |
| HBL, Meezan, UBL, MCB, Allied, Alfalah, Faysal, HabibMetro, Askari | No public consumer account-reading API; integrations are merchant gateways or corporate deals | https://dev.to/danishzulfiqar/i-built-a-finance-engine-that-reconciles-bank-emails-sms-and-pdf-statements-into-one-ledger-69 |
| BankIslami aik Connect | Partial exception: balance/mini-statement APIs, but corporate partnership (meetings, NDA, UAT, agreement) | https://aikdigital.io/aik-connect/ |
| Raast | Instant-payment rail; a Raast ID gives no access to account history | https://www.sbp.org.pk/our-operations/payment-systems |
| SBP Open Banking | **Draft** regulations for consultation 30 Oct 2026; no final rules/commencement as of 22 Dec 2026 review | https://www.sbp.org.pk/assets/documents/press-release/PR-30-October-2026.pdf · https://openfinancestudio.com/markets/pakistan/ |
| Sandbox aggregators | Neem, Digi Khata, Swich tested in SBP sandbox; SBP said testing ≠ approval | https://www.sbp.org.pk/assets/documents/press-release/pr-06-jan-2026.pdf |
| Setl (aggregator) | "Today account data comes from statements the customer provides. Direct bank connections open as each institution joins." | https://www.joinsetl.com/ |
| SMS parsing | Play restricts SMS permissions; "SMS-based money management" is a possible temporary exception with declaration/review — approval not guaranteed | https://support.google.com/googleplay/android-developer/answer/10208820?hl=en |

**Decision (implemented Phase 12):** manual account presets
(Cash always ON, Easypaisa, JazzCash, Raast, SadaPay, NayaPay,
major banks) with honest "Manual balance · not connected" copy.
Never ask users for bank passwords/PINs/OTPs, never scrape
banking apps. **Version 2:** watch SBP open-banking final rules,
then partner with an authorized aggregator/TPP or become one;
merchant gateways only for collecting our own subscription.
Cheapest automation before that: CSV statement import, then PDF
import, then paste-an-SMS parsing; optional on-device SMS capture
only with Play declaration + prominent disclosure.

## 2. What users want (2025–2026), Pakistan-weighted

Access notes: Reddit direct search returned nothing (secondary
summaries only); Quora results were mostly promotional/India;
Pinterest shows design inspiration, not demand
(https://www.pinterest.com/ideas/expense-tracker-design/905866305310/).
Pakistani competitor pages (HissabAI, Batwa, Kepto, Jayb) are
vendor-written — their convergence is a market signal, not survey
evidence.

Evidence:
- Friction kills retention: only 34% of US adults tracked
  spending in prior 30 days (Bankrate Mar 2025)
  https://www.cpapracticeadvisor.com/2025/06/10/more-than-two-thirds-of-americans-arent-reviewing-their-budgets-survey-reveals/162791/
  Missed entries: forgot 53.72%, too busy 39%, category confusion
  33.56% (4,639-user study) https://getkinance.com/blog/why-expense-tracking-fails
- Global complaints: broken bank sync, ads/subscriptions, data
  loss on phone change https://rudnyi.dev/blog/stato-vs-competitors ·
  https://pocketclear.app/blog/best-money-manager-alternative.html
- Pakistan context: 79.2M branchless-banking app users vs 24.1M
  mobile-banking (SBP FY25, as reported)
  https://www.simpaisa.com/blogs/mobile-wallet-vs-bank-account-how-pakistani-businesses-should-think-about-payment-acceptance/
- DigiKhata 5M+ downloads proves digital khata demand among
  shopkeepers (personal use is an inference)
  https://play.google.com/store/apps/details/DigiKhata_Easy_Digital_Khata?id=com.androidapp.digikhata&hl=en_AU&gl=PK
- Committees: ~41% (Oraan) / 34% (Karandaaz) of Pakistanis saved
  via committees https://www.dawn.com/news/1725956
- Household phone access >96% but individual ownership ~50%,
  internet use 57% (HIES 2024–25)
  https://pakobserver.net/how-many-pakistanis-have-mobile-phones-access-to-internet-2025-survey-results-reveal/

Ranked for Ahmed's users (★ = already in app):
1. ★ Roman Urdu AI entry (voice/text, confirmation + Undo)
2. ★ Cash + Easypaisa/JazzCash/bank manual accounts, transfers
   not counted as expense — add salary-day month start later
3. ★ Offline-first, low-end Android performance
4. ★ Udhar khata per person + due dates/reminders (Phase 12);
   WhatsApp share-statement later
5. ★ Data safety: cloud backup, export, undo (add 30-day trash)
6. ★ Bill reminders + safe-to-spend (Phase 12 notifications)
7. **Committee / BC tracker** — strongest missing feature
8. Shared/family expenses + splits
9. Statement CSV/PDF import; paste-SMS parsing (privacy-first)
10. Zakat calculator + Ramadan reminder (opt-in, disclaimer)
11. Simple budgets/goals/weekly view, no guilt framing
12. Transparent low-PKR monetisation, no ads during entry,
    never paywall export of the user's own data

## 3. Design for Pakistani users — evidence, not stereotypes

- Reach: 194M cellular connections (75.9%) but 117M internet
  users (45.6%) — mobile-first, offline-tolerant, light.
  https://datareportal.com/reports/digital-2026-pakistan
- Barriers are literacy/skills, handset affordability, relevance,
  safety — data is cheap; 32% of aware non-users cite
  reading/writing difficulty vs 5% data cost.
  https://www.brecorder.com/news/print/40439704 ·
  https://profit.pakistantoday.com.pk/2026/11/20/pakistan-emerges-as-most-improved-country-in-asia-pacific-mobile-connectivity-index-in-2025-but-major-barriers-persist-adb
- Language: Karandaaz toolkit defaulted English with easy Urdu
  switch; Roman Urdu is the texting preference (poor Urdu
  keyboards) — supports Roman Urdu AI input, not necessarily
  Roman Urdu UI labels.
  https://spi-online.org/files/ressources/Dimension%203/122%20Design%20Toolkit--Design%20for%20Mobile%20Money%20Smartphone%20App%20for%20Financial%20Inclusion%20in%20Pakistan.pdf ·
  https://ar5iv.labs.arxiv.org/html/1811.11983
- Simplicity: low-literate users failed complex wallet UIs;
  "one task on each screen", icons+labels, audio help help.
  http://samiaibtasam.com/wp-content/uploads/2018/06/ibtasam_ictd2017.pdf
- Trust: usefulness, ease, digital literacy, trust, security,
  cost drive adoption (Punjab n=454); digital = 88% of retail
  transactions by number (SBP FY25). Explicit confirmations,
  history, undo, honest error states are the trust surface.
  Never imply SBP licensing we don't have.
  https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2022.873708/full ·
  https://www.sbp.org.pk/assets/documents/press-release/press/2025/Pr-03-Nov-2025.pdf
- Color: **no credible Pakistan-specific palette evidence** —
  keep Ahmed's premium palette, contrast for bright light/low-end
  screens. Easypaisa/JazzCash colors are brand recognition.
- Islamic finance is material: ~23.7% of banking assets /
  29.2% of deposits (Jun 2026 as reported), riba elimination
  deadline 31 Dec 2027. Optional zakat calculator (2.5% above
  nisab, "estimate, not fatwa"), interest-free framing,
  Ramadan reminders — opt-in.
  https://bankguidepk.com/islamic-banking-pakistan/ ·
  https://www.halalwallet.pk/halal-finance-guide

Adopt now: English UI + Roman Urdu AI (done), one-task screens,
icon+label, large targets, offline-first, confirmations/undo.
Later: Urdu UI toggle, voice help, zakat, committee tracker.

## 4. What remains to build (honest gap list)

Free / no budget needed:
- Committee/BC tracker (biggest missing PK feature)
- Zakat calculator (opt-in, disclaimer)
- CSV statement import; paste-SMS parsing
- 30-day trash/restore; salary-day month start
- Urdu UI toggle; WhatsApp khata statement share
- Gemini Edge-Function proxy (key off the client) — before
  public release; Supabase free tier covers it
- Phase 11 audit deferred: silent-save failures, delete
  confirms, narrow-width/200%-text device pass, Home sync line
- Notification tap routing to bill/khata detail

Paid / budget-gated:
- Domain + Resend custom SMTP (production email)
- Google Play account ($25) → release SHA-1, store listing
- RevenueCat + Premium pricing decision (needs Play first)
- iOS: Apple Developer ($99/yr), iOS Google client, live test
- Phone OTP (SMS per login) — skipped by Ahmed's decision
- Bank/wallet linking — Version 2, waits on SBP open banking
  final rules + authorized aggregator partnership
