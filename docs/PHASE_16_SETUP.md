# Phase 16 — Major language, center +, Plan in menu, skills

Ahmed ki list, sab is phase mein. **Koi migration nahi hai**
(language preference migration 14 se sync hoti hai; starting
balance cash mein fold hota hai maujooda sync se).

## Skills pehle install, phir implement

6 repos inspect kiye (koi script run nahi ki, koi file copy nahi
ki — own-words distilled summaries, license/attribution har
SKILL.md ke oper):

| Repo | Installed skill | License |
|---|---|---|
| kamranbekirovyz/skills | `kamran_flutter_ui_essentials` | koi license nahi — sirf principles, sibling remote-catalog skill install NAHI ki (supply-chain risk) |
| noumanzindani/mobile-app-uiux-pro-max-skill | `nouman_mobile_uiux` | Apache-2.0 |
| ChunkyTofuStudios/flutter-skills | `chunky_design_polish` | MIT |
| thienqo/flutter-skills | `thienqo_flutter_ui_nav_i18n_motion` | BSD-3 |
| lukas-hinterleitner/visual-app-skills | `lukas_flutter_visual_test` | Apache-2.0 |
| SpellbourneDZ/ui-design-skill | `spellbourne_ui_design` + `spellbourne_ui_art_direction` | MIT |

Konsi skill ne konsa change drive kiya:
- **kamran_flutter_ui_essentials** — Privacy/AI data use screens ka
  bottom padding MediaQuery viewPadding se (system buttons ke
  peeche content nahi chhupta), list padding pattern.
- **nouman_mobile_uiux** — bottom nav: 4 labeled destinations +
  center primary action, selected state sirf color se nahi,
  48dp targets, RTL/text-expansion headroom, drawer overflow.
- **thienqo_flutter_ui_nav_i18n_motion** — i18n completeness
  (dictionary + template word-order per language), navigation
  shell/back behavior, implicit AnimatedSwitcher motion with
  reduced-motion path.
- **chunky_design_polish** — existing tone/tokens lock karke polish,
  koi naya font/color/component library nahi.
- **spellbourne_ui_design / art_direction** — hierarchy pehle,
  anti-slop gate: center + ek memorable primary action, baqi calm.
- **lukas_flutter_visual_test** — device evidence checklist neeche;
  analyze/tests screen ka saboot nahi, Ahmed ki phone screenshots
  hi visual verification hain.

### Rive (rive.app) verdict

Rive website/tool hai, skill nahi — "install" nahi ho sakta.
Research: Flutter `rive` package (pub.dev) ka runtime MIT/free
hai, koi royalty nahi; lekin `.riv` file banane ke liye Rive
editor/account chahiye, free export par Rive splash screen aata
hai, paid plan (Cadet ~$9/month) splash hatata hai. Is environment
mein editor/account nahi, is liye `.riv` asset author nahi ho
saka aur jhoota asset nahi lagaya. Us ke badle equivalent Flutter
animation implement hai: AI pill ke 3 jumlay fade/slide se rotate
hote hain (reduced-motion par static). Agar Ahmed Rive account
bana kar `.riv` export dein (ya paid plan lein), to `rive` package
add karke AI button/empty state par laga sakte hain.

## Kya change hua

1. **Major language fix** — English select = sab English, Roman
   Urdu = sab Roman Urdu, اردو = sab Urdu (RTL). Dictionary
   (`lib/app/translations.dart`, 400+ entries) + template
   translations (word order har zubaan ki apni) deep forms, auth,
   privacy, errors, notifications, AI confirmations, menu, Plan,
   khata/committee/zakat/trash/settings sab cover karte hain.
   AI chat jawab bhi selected language mein (Gemini prompt +
   on-device help). User data/naam/amount nahi badalte.
   Imandari: kuch lambi AI clarification lines (zakat guided flow
   ke sawal) abhi Roman Urdu mein hain English/Urdu mode mein —
   agli phase mein unki bhi dictionary entries banengi.
2. **Cash box khatam** — Home ki cash line aur Profile ka Cash
   hisaab box dono gayab. Balance total waisa hi dikhta hai.
3. **Nav redesign** — Plan tab khatam. Bottom nav: Home,
   Activity, **center raised +** (har tab se add), Insights,
   Profile. Plan ☰ menu mein chala gaya (Plan, Udhar Khata,
   Committee/BC, Zakat, Trash, Settings). AI pill purani +
   wali jagah bottom-right, **sirf Home par** (purana rule rakha),
   3 jumlay animate/rotate: "Ask AI / Add expense using AI /
   Ask about zakat" (zubaan ke mutabiq).
4. **Header** — Home par "AI Money Management" **Bold**; baqi
   tabs par app name nahi, tab ka naam, app name se thoda chota.
   ☰ fixed har tab par.
5. **Starting balance khatam** — Profile se setting gayab; purani
   value Cash balance mein fold ho jati hai, total bilkul wahi
   (test se sabit), sync ke baad bhi.
6. **Privacy & AI data use** — neeche ka content phone buttons ke
   peeche nahi chhupta; delete-account/trash screens bhi audit +
   fix (bottom inset padding).

## Run

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT-REF.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-OR-PUBLISHABLE-KEY --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR-WEB-CLIENT-ID.apps.googleusercontent.com --dart-define=GEMINI_API_KEY=YOUR-GEMINI-KEY
```

Asal values sirf apne computer par — chat/GitHub mein kabhi nahi.

## Test checklist (number se report karein)

1. Profile → Language English: har screen English (menu, Plan,
   khata, zakat, privacy, notifications). Phir Roman Urdu: sab
   Roman. Phir اردو: sab Urdu + RTL.
2. AI chat teeno zubaanon mein jawab de (salam / khata kahan hai).
3. Home par cash wali line/box nahi; Profile mein Cash box aur
   Starting balance nahi; total balance pehle jaisa.
4. Neeche center mein bada + har tab par; dabane se add menu.
   Plan tab nahi; ☰ menu mein Plan sab se oper.
5. AI pill bottom-right sirf Home par, jumlay badalte hue.
6. Home header Bold app name; Activity/Insights/Profile par tab
   ka naam chota.
7. Privacy and AI data use khol kar neeche tak scroll — aakhri
   line phone buttons ke oper nazar aye.
8. Back button: tab se Home, menu se band, Plan (menu se khula)
   se back shell par.
9. Logout/login + Sync now: language aur balance wapas.
