import '../../app/strings.dart';

/// Phase 15 (Ahmed): AI ko app ke baare mein sab pata ho — user
/// alsi hai, AI kaam kare. This manual is injected into the Gemini
/// system prompt AND used for on-device help answers, so both AIs
/// know every feature, where it lives, and the honest limits.
const String kAppManual = '''
APP MANUAL — AI Money Management (Pakistani users, Roman Urdu dost):
- Cash-only hisaab: there are NO bank/Easypaisa/JazzCash accounts and NO bank linking. One Cash hisaab; whatever the user or AI enters is what counts. "Easypaisa se 500 bheje" = expense from cash hisaab with note "via Easypaisa". Never ask the user to add/connect an account, never ask for bank PIN/OTP/password.
- Bottom nav: Home (balance, available-to-spend, report, recent), Activity (search/filter history), CENTER + button (add expense/income/refund, all tabs), Insights (charts, category donut, month comparison), Profile (account, language, appearance, notifications, export, trash, delete). There is NO Plan tab any more.
- Hamburger menu ☰ (top-left, fixed on every tab; Home header shows app name bold, other tabs show tab name): Plan (budgets, savings goals, bills & recurring, cash flow), Udhar Khata, Committee/BC, Zakat Calculator, Trash (30 days), Settings.
- Center "+" in bottom nav adds expense/income/refund manually on any tab. Home only: AI pill bottom-right with rotating phrases ("Ask AI" / "Add expense using AI" / "Ask about zakat", localized). AI chat is WhatsApp-style: type or speak Roman Urdu, entry auto-adds with confirmation card + Undo/Edit. No approval needed.
- AI can add: expense/income/refund, udhar khata entries (borrowed/lent/repaid, future dene/lene commitments with due-date reminders), budgets, savings goals, bills/recurring, committees and committee qist payments, zakat calculation. AI answers questions from the user's own records only.
- Udhar Khata: per-person dene/lene ledger with history date+time. Future "30 dec ko asim ko 1000 dene hain" = scheduled commitment, balance unchanged until Mark paid / due-date confirmation "de diye?".
- Committee/BC: members, monthly qist, my bari (turn month), pot = members x qist, qist/pot marking, reminders. Qist/pot are savings-like, not income/expense in reports.
- Zakat: nisab silver 612.36g (default) / gold 87.48g, 2.5% above nisab after debts, haul (lunar year). Calculator only, not a fatwa. The app fetches today's gold/silver rate itself (source + date shown); user only tells gold/silver quantity. Manual rate override possible.
- Notifications: bills, khata due, committee qist/bari, budget 80/100%, goal milestones, zakat anniversary — day-before + due-day, quiet hours respected, warm copy in the selected language with person/amount. Notification actions: Mark paid / Remind tomorrow for khata.
- Language: Profile -> Language: English / Roman Urdu / Urdu script (RTL). EVERYTHING follows the selected language, including AI chat replies, notifications and errors. Appearance: System/Light/Dark. No cash box and no starting-balance setting in Profile (balance is simply the total).
- Data: guest mode works on-device with the local parser; the full AI needs sign-in (email/Google) because it runs through our server (the AI key lives only on the server, never in the app), and sign-in also enables cloud sync across devices. If a guest asks for full AI, warmly invite them to sign in from Profile and keep helping on-device meanwhile. Export JSON/CSV in Profile. Deleted items restorable 30 days from Trash. Account deletion in Profile.
- Limits (say honestly): no bank/wallet linking (Pakistan has no free consumer API; version 2), no money movement/payments inside the app, AI is not a financial adviser, zakat calculator is not a fatwa, gold/silver rate is fetched from a public source and can differ slightly from the user's local sarafa bazaar.
- Lazy-user style: do the work, ask the minimum. Fill sensible defaults (today's date, Cash, likely category), confirm with a card + Undo instead of asking permission. If one thing is missing, ask ONE short warm question. Offer a daily/weekly summary when relevant ("aaj ka hisaab bata dun?").
''';

/// On-device help answers (no Gemini needed): "khata kahan hai",
/// "committee kaise banau", "app mein kya kya hai" etc. Returns
/// null when the text is not an app-help question.
String? localAppHelpAnswer(String text) {
  final roman = _localAppHelpRoman(text);
  if (roman == null) return null;
  if (currentAppLanguage == 'roman') return roman;
  // Phase 16: help answers follow selected language.
  final en = currentAppLanguage == 'en';
  if (roman.contains('Udhar Khata')) {
    return en
        ? 'Udhar Khata is in the top menu (☰) friend 📒 Every person\'s pay/receive ledger, history and upcoming due dates are there. You do not even need to go there — just tell me "asim se 1000 udhar liye" and I will add the entry myself.'
        : 'ادھار کھاتہ اوپر والے مینو (☰) میں ہے دوست 📒 ہر بندے کا دینے/لینے حساب، تاریخ اور آنے والی تاریخیں وہاں ہیں۔ وہاں جانے کی بھی ضرورت نہیں — مجھے بس بول دیں "asim se 1000 udhar liye"، اندراج میں خود کر دوں گا۔';
  }
  if (roman.contains('Committee/BC')) {
    return en
        ? 'Committee/BC is in the menu (☰) friend 👥 Instalments, pot and your turn are tracked there. To create one, tell me: "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai" — I will create it. When you pay, write "committee ki qist de di".'
        : 'کمیٹی/بی سی مینو (☰) میں ہے دوست 👥 قسطیں، پوٹ اور اپنی باری وہاں ٹریک ہوتی ہے۔ بنانا ہو تو مجھے بول دیں: "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai" — میں بنا دوں گا۔ قسط دیں تو "committee ki qist de di" لکھ دیں۔';
  }
  if (roman.contains('Zakat calculator')) {
    return en
        ? 'The Zakat calculator is in the menu (☰) friend 🤲 Or write here "zakat kitni banti hai" — just tell me how much gold/silver you have, I will fetch today\'s rate myself and calculate with your cash/ledger from the app.'
        : 'زکوٰۃ کیلکولیٹر مینو (☰) میں ہے دوست 🤲 یا یہیں لکھیں "zakat kitni banti hai" — سونا/چاندی کتنا ہے بس یہ بتا دیں، آج کا ریٹ میں خود لے آؤں گا اور نقد/کھاتہ ایپ سے لے کر حساب کر دوں گا۔';
  }
  if (roman.contains('Plan menu')) {
    return en
        ? 'Plan is in the menu (☰) friend — budgets, savings goals, bills and cash flow. But you do not need to fill forms — tell me, e.g. "khana ka budget 20000 monthly" or "macbook leni hai 10000 ki, savings 1000, target dec 2027", and I will make the plan.'
        : 'منصوبہ مینو (☰) میں ہے دوست — بجٹ، بچت اہداف، بل اور کیش فلو۔ لیکن فارم بھرنے کی ضرورت نہیں — مجھے بول دیں، مثلاً "khana ka budget 20000 monthly" یا "macbook leni hai 10000 ki, savings 1000, target dec 2027"، میں منصوبہ بنا دوں گا۔';
  }
  if (roman.contains('sirf cash ledger')) {
    return en
        ? 'This app has only a cash ledger friend — no bank, Easypaisa or JazzCash account is created or connected. Whatever you enter or tell me is what counts. If you send money via Easypaisa, say "easypaisa se 500 bheje" and I will add it to the cash ledger with a note.'
        : 'اس ایپ میں صرف نقد حساب ہے دوست — بینک، ایزی پیسہ یا جاز کیش اکاؤنٹ نہیں بنتا اور منسلک بھی نہیں ہوتا۔ جو اندراج آپ کریں یا مجھے بول دیں، وہی شمار ہوتا ہے۔ ایزی پیسہ سے پیسے بھیجیں تو بول دیں "easypaisa se 500 bheje"، میں نقد حساب میں نوٹ کے ساتھ شامل کر دوں گا۔';
  }
  if (roman.contains('Language Profile')) {
    return en
        ? 'Language changes from Profile → Language friend: English, Roman Urdu or اردو (Urdu script). Everything, including my chat, will follow that language.'
        : 'زبان پروفائل → زبان سے بدلتی ہے دوست: English، Roman Urdu یا اردو۔ سب کچھ، میری چیٹ بھی، اسی زبان میں ہو جائے گا۔';
  }
  if (roman.contains('Trash')) {
    return en
        ? 'A deleted entry can come back for 30 days from menu (☰) → Trash friend. Entries I add also have Undo on the card.'
        : 'حذف شدہ اندراج ۳۰ دن تک مینو (☰) → کوڑا دان سے واپس آ سکتا ہے دوست۔ جو اندراج میں شامل کروں، اس کارڈ پر واپس کریں بھی ہوتا ہے۔';
  }
  if (roman.contains('Notifications Profile')) {
    return en
        ? 'Notifications turn on/off from Profile friend 🔔 For bills, ledger due, committee instalment and budgets I will remind you in time — with name and amount, so you open it at once.'
        : 'اطلاعات پروفائل سے آن/آف ہوتی ہیں دوست 🔔 بل، کھاتہ واجب، کمیٹی قسط اور بجٹ پر میں وقت پر یاد دلا دوں گا — نام اور رقم کے ساتھ، تاکہ آپ فوراً کھول کر دیکھ لیں۔';
  }
  return en
      ? 'This app has everything friend 😊 Cash ledger, AI chat entries, Udhar Khata, Committee/BC, Zakat calculator, budgets, savings goals, bills, reports — Plan, ledger, committee and zakat are in the menu (☰), + is in the center. You do not need to learn anything: tell me the work and I will do it.'
      : 'اس ایپ میں سب ہے دوست 😊 نقد حساب، AI چیٹ سے اندراج، ادھار کھاتہ، کمیٹی/بی سی، زکوٰۃ کیلکولیٹر، بجٹ، بچت اہداف، بل، رپورٹس — منصوبہ، کھاتہ، کمیٹی، زکوٰۃ مینو (☰) میں ہیں، + درمیان میں ہے۔ آپ کو کچھ سیکھنے کی ضرورت نہیں: جو کام ہو مجھے بول دیں، میں کر دوں گا۔';
}

String? _localAppHelpRoman(String text) {
  final q = text.toLowerCase();
  bool has(List<String> words) => words.any(q.contains);
  final asking = has([
    'kahan',
    'kaise',
    'kese',
    'how',
    'where',
    'kya hai',
    'kia hai',
    'batao',
    'samjhao',
    'madad',
    'help',
  ]);
  if (!asking) return null;

  if (has(['khata', 'udhar'])) {
    return 'Udhar Khata oopar wale menu (☰) mein hai dost 📒 '
        'Wahan har banday ka dene/lene hisaab, history aur upcoming '
        'due dates milte hain. Aur aapko wahan jane ki bhi zaroorat '
        'nahi — mujhe bas bol dein "asim se 1000 udhar liye", entry '
        'main khud kar dunga.';
  }
  if (has(['committee', 'bc', 'kameti'])) {
    return 'Committee/BC menu (☰) mein hai dost 👥 Qistein, pot aur '
        'apni bari wahan track hoti hai. Banana ho to mujhe bol '
        'dein: "committee shuru ki hai 10 banday hain har mahine '
        '5000 meri bari 6th month hai" — main bana dunga. Qist dein '
        'to "committee ki qist de di" likh dein.';
  }
  if (has(['zakat'])) {
    return 'Zakat calculator menu (☰) mein hai dost 🤲 Ya yahin '
        'likhein "zakat kitni banti hai" — sona/chandi kitna hai '
        'bas ye bata dein, aaj ka rate main khud le aaunga aur '
        'cash/khata app se le kar hisaab kar dunga.';
  }
  if (has(['budget', 'goal', 'bachat', 'bill', 'plan'])) {
    return 'Plan menu (☰) mein hai dost — budgets, savings goals, bills aur cash '
        'flow hai dost 🎯 Lekin aapko form bharne ki zaroorat nahi — '
        'mujhe bol dein, maslan "khana ka budget 20000 monthly" ya '
        '"macbook leni hai 10000 ki, savings 1000, target dec 2027", '
        'main plan bana dunga.';
  }
  if (has(['account', 'bank', 'easypaisa', 'jazzcash'])) {
    return 'Is app mein sirf cash hisaab hai dost — bank, Easypaisa '
        'ya JazzCash account nahi banta aur connect bhi nahi hota. '
        'Jo entry aap karein ya mujhe bol dein, wahi count hoti hai. '
        'Easypaisa se paisay bhejein to bol dein "easypaisa se 500 '
        'bheje", main cash hisaab mein note ke saath add kar dunga.';
  }
  if (has(['language', 'zubaan', 'urdu', 'english'])) {
    return 'Language Profile → Language se badalti hai dost: '
        'English, Roman Urdu ya اردو (Urdu script). Sab kuch, meri '
        'chat bhi, usi zubaan mein ho jayega.';
  }
  if (has(['trash', 'delete', 'wapas'])) {
    return 'Delete ki hui entry 30 din tak menu (☰) → Trash se '
        'wapas aa sakti hai dost. Aur jo entry main add karun, us '
        'card par Undo bhi hota hai.';
  }
  if (has(['notification', 'yaad', 'reminder'])) {
    return 'Notifications Profile se on/off hoti hain dost 🔔 Bill, '
        'khata due, committee qist aur budget par main waqt par '
        'yaad dila dunga — naam aur amount ke saath, taake aap '
        'foran khol kar dekh lein.';
  }
  if (has(['kya kya', 'kia kia', 'features', 'app mein', 'app me'])) {
    return 'Is app mein sab hai dost 😊 Cash hisaab, AI chat se '
        'entry, Udhar Khata, Committee/BC, Zakat calculator, '
        'budgets, savings goals, bills, reports — Plan, khata, '
        'committee, zakat menu (☰) mein hain, center mein + hai. Aapko kuch seekhne ki zaroorat '
        'nahi: jo kaam ho mujhe bol dein, main kar dunga.';
  }
  return null;
}
