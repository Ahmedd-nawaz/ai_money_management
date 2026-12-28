# Phase 15 — setup aur test checklist

Ahmed ki 5 cheezein, sab is phase mein hain. **Koi migration nahi
hai is phase mein** (migration 15 ki zaroorat nahi pari — cash
merge maujooda accounts table + sync tombstone se hota hai).
Migrations 13/14 agar abhi tak apply nahi kiye to woh pehle kar
lein (docs/PHASE_13_SETUP.md, docs/PHASE_14_SETUP.md).

## Kya change hua

1. **Fixed header** — ☰ menu + "AI Money Management" har tab par
   oper fixed (pinned) hai, scroll par gayab nahi hota, aur font
   size/weight har tab par bilkul ek jaisa hai. Home par pehle
   naam chota tha, wo fix ho gaya. Urdu (RTL) mein bhi sahi.
2. **AI chat keyboard** — keyboard khulte hi chat oper shift ho
   jati hai, last message keyboard ke oper nazar aata hai;
   keyboard band karne par wapas neeche. Writing box keyboard ke
   saath chipka rehta hai, bilkul WhatsApp jaisa.
3. **Sirf cash hisaab** — bank/Easypaisa/JazzCash accounts khatam.
   **Data safe hai:** agar pehle bank/wallet accounts thay, unka
   balance aur saari entries Cash mein merge ho jati hain, total
   balance wahi rehta hai, purani entry par note lag jata hai
   "via Easypaisa" waghera. Cloud par merged accounts tombstone
   ho jate hain (sync), guest mode mein bhi merge hota hai.
   AI ko "easypaisa se 500 bheje" bolein to expense Cash mein
   note "via Easypaisa" ke saath add hota hai — account nahi
   banta, PIN/OTP kabhi nahi manga jata.
4. **AI ko poori app aati hai + aaj ka rate khud lata hai**
   - AI ke paas app ki mukammal manual hai: har feature kahan hai
     (☰ menu mein Khata/Committee/Zakat/Trash/Settings, Plan mein
     sirf budgets/goals/bills/cash flow), kaise kaam karta hai,
     limits kya hain. "Khata kahan hai?" "Committee kaise banau?"
     poochein — AI jawab bhi dega aur wahin chat mein bana bhi
     dega. Kam sawal, defaults khud, kaam AI karega (alsi user
     ke liye 😂).
   - **Sona/chandi rate:** "aaj sona ka rate kitna hai" poochein
     ya "zakat kitni banti hai" — AI khud aaj ka rate fetch kar
     ke lata hai, source + date ke saath. Rate per tola aur per
     gram, 24K aur 22K, chandi bhi.
   - Sach ye hai: APGJSA (sarafa association) ka koi free API
     nahi hai, wo roz announce karti hai aur khabrein chhapti
     hain. Is liye app international rate ko PKR mein convert kar
     ke lata hai (free, no-key sources: xaus.com, fallback
     gold-api.com + exchangerate-api). Pakistan sarafa rate
     thora sa zyada hota hai (28 Dec 2026 ko sarafa 382,536/tola
     tha, international hisaab ~372,116/tola). Is liye AI hamesha
     source/date batata hai aur aap sarafa rate dein to wahi use
     hota hai (manual override). Internet na ho to purana cached
     rate date ke saath, warna AI rate invent nahi karta — aap se
     poochta hai. Zakat screen par bhi "Aaj ka rate le aao"
     button hai aur rate khud prefill ho jata hai.
5. **Alive layout** — research docs/RESEARCH_PHASE15_ALIVE.md mein
   hai. Short mein: WhatsApp message animation se nahi khulta,
   pehchane hue bande + specific adhoori baat + ek-tap action se
   khulta hai. Isi liye:
   - Home par waqt + naam ke saath salaam ("Subah bakhair,
     Ahmed 👋"), haftay ki narm consistency ("is haftay 4 din
     hisaab update kiya") — streak tootne ka guilt nahi.
   - Ek useful insight card: kal kis ko kitne dene hain, committee
     bari, goal kitna bacha — jo sab se ahem ho wahi.
   - Balance number animate hota hai, chart draw-in, halki
     haptics (tab/+ /send par), AI confirmation par check pop.
   - Notifications personal Roman Urdu: "Asim ko kal PKR 1,000
     dene hain dost 💸" aur notification se hi **Mark paid ✅ /
     Kal yaad dilao** buttons (Android). Quiet hours aur settings
     pehle ki tarah respect hote hain.
   - Koi dark pattern nahi: sharminda karna, jhooti urgency,
     gambling-style reward — bilkul nahi. Reduced motion on ho to
     animations band.

Design audit (light pass): header consistency, cash tile, insight
card aur rate button maujooda palette/spacing tokens par hain;
accent sirf ahem jagah; touch targets 48dp; dark/light dono check
kiye gaye tests mein. Deferred: notification privacy levels,
weekly dost summary, home widget, monthly recap.

## Ahmed ke steps

1. Zip extract karke project folder par copy karein.
2. Commit + push (Muse push nahi kar sakta).
3. Run (apni asal values sirf apne computer par, chat/GitHub mein
   kabhi nahi):

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT-REF.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-OR-PUBLISHABLE-KEY --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR-WEB-CLIENT-ID.apps.googleusercontent.com --dart-define=GEMINI_API_KEY=YOUR-GEMINI-KEY
```

Koi naya dashboard step nahi. Rate fetch ke liye koi key/account
nahi chahiye — free sources hain.

## Test checklist (number se report karein)

1. Har tab (Home/Activity/Plan/Insights/Profile) par ☰ + app naam
   oper fixed hai, size sab par ek jaisa, scroll karne par naam
   wahin rehta hai.
2. Urdu language mein header RTL sahi dikhta hai.
3. AI chat mein lambi chat kholein, keyboard kholein — last
   message keyboard ke oper hai; keyboard band karein — chat
   wapas neeche aa jati hai.
4. Profile mein sirf "Cash hisaab" hai, Add account / bank /
   Easypaisa picker nahi. Agar purane accounts thay: total
   balance pehle jitna hi hai, purani entries maujood hain note
   "via ..." ke saath. Logout/login ke baad bhi sirf Cash hai
   aur balance wahi hai.
5. AI chat: "easypaisa se 500 bheje" — expense add, note via
   Easypaisa, koi account nahi bana. Undo kaam karta hai.
6. AI chat: "khata kahan hai" aur "committee kaise banau" — AI
   sahi jagah batata hai aur chat mein banaane ki offer karta hai.
7. AI chat: "aaj sona ka rate kitna hai" — rate source + date ke
   saath aata hai (per tola/gram, 24K/22K, chandi). Internet band
   karke dobara poochein — cached date ke saath ya saaf "fetch
   nahi ho saka", invent nahi karta.
8. AI chat: "zakat kitni banti hai" — sirf sona/chandi ki miqdar
   poochta hai, rate khud lata hai, hisaab save hota hai.
9. ☰ → Zakat calculator: rate khud prefill, "Aaj ka rate le aao"
   button kaam karta hai, rate haath se badal bhi sakte hain.
10. Home: salaam + consistency line + insight card dikhta hai;
    balance change par number animate hota hai.
11. Khata commitment kal ki date par banayein — notification
    personal copy ke saath aaye, Mark paid / Kal yaad dilao
    buttons kaam karein (ye asal device par hi confirm hoga).
12. Sync: entry add karke Sync now, logout/login — data wapas,
    sirf Cash account.

## Caveats

- Rate international hai, sarafa se thora kam ho sakta hai —
  zakat ke liye sarafa rate mile to wo dein. Ye calculator hai,
  fatwa nahi.
- Notification action buttons Android par hain; iOS par tap se
  app khul kar confirm poochta hai.
- Gemini key abhi bhi sirf testing ke liye local run command
  mein hai; public release / build share karne se pehle server
  proxy zaroori hai (deferred, Ahmed ke kehne par).
