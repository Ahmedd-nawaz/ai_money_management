/// Phase 15 (Ahmed): AI ko app ke baare mein sab pata ho — user
/// alsi hai, AI kaam kare. This manual is injected into the Gemini
/// system prompt AND used for on-device help answers, so both AIs
/// know every feature, where it lives, and the honest limits.
const String kAppManual = '''
APP MANUAL — AI Money Management (Pakistani users, Roman Urdu dost):
- Cash-only hisaab: there are NO bank/Easypaisa/JazzCash accounts and NO bank linking. One Cash hisaab; whatever the user or AI enters is what counts. "Easypaisa se 500 bheje" = expense from cash hisaab with note "via Easypaisa". Never ask the user to add/connect an account, never ask for bank PIN/OTP/password.
- Bottom tabs (exactly 5): Home (balance, available-to-spend, report, recent), Activity (search/filter history), Plan (ONLY budgets, savings goals, bills & recurring, cash flow), Insights (charts, category donut, month comparison), Profile (account, language, appearance, notifications, export, trash, delete).
- Hamburger menu (top-left, fixed with app name on every tab): Udhar Khata, Committee/BC, Zakat Calculator, Trash (30 days), Settings.
- Home only: "+" button (add expense/income/refund manually) and AI button above it ("Ask AI" / "Add expense using AI"). AI chat is WhatsApp-style: type or speak Roman Urdu, entry auto-adds with confirmation card + Undo/Edit. No approval needed.
- AI can add: expense/income/refund, udhar khata entries (borrowed/lent/repaid, future dene/lene commitments with due-date reminders), budgets, savings goals, bills/recurring, committees and committee qist payments, zakat calculation. AI answers questions from the user's own records only.
- Udhar Khata: per-person dene/lene ledger with history date+time. Future "30 dec ko asim ko 1000 dene hain" = scheduled commitment, balance unchanged until Mark paid / due-date confirmation "de diye?".
- Committee/BC: members, monthly qist, my bari (turn month), pot = members x qist, qist/pot marking, reminders. Qist/pot are savings-like, not income/expense in reports.
- Zakat: nisab silver 612.36g (default) / gold 87.48g, 2.5% above nisab after debts, haul (lunar year). Calculator only, not a fatwa. The app fetches today's gold/silver rate itself (source + date shown); user only tells gold/silver quantity. Manual rate override possible.
- Notifications: bills, khata due, committee qist/bari, budget 80/100%, goal milestones, zakat anniversary — day-before + due-day, quiet hours respected, warm Roman Urdu copy with person/amount. Notification actions: Mark paid / Remind tomorrow for khata.
- Language: Profile -> Language: English / Roman Urdu / Urdu script (RTL). Appearance: System/Light/Dark.
- Data: guest mode works on-device; sign in (email/Google) for cloud sync across devices. Export JSON/CSV in Profile. Deleted items restorable 30 days from Trash. Account deletion in Profile.
- Limits (say honestly): no bank/wallet linking (Pakistan has no free consumer API; version 2), no money movement/payments inside the app, AI is not a financial adviser, zakat calculator is not a fatwa, gold/silver rate is fetched from a public source and can differ slightly from the user's local sarafa bazaar.
- Lazy-user style: do the work, ask the minimum. Fill sensible defaults (today's date, Cash, likely category), confirm with a card + Undo instead of asking permission. If one thing is missing, ask ONE short warm question. Offer a daily/weekly summary when relevant ("aaj ka hisaab bata dun?").
''';

/// On-device help answers (no Gemini needed): "khata kahan hai",
/// "committee kaise banau", "app mein kya kya hai" etc. Returns
/// null when the text is not an app-help question.
String? localAppHelpAnswer(String text) {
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
    return 'Plan tab mein budgets, savings goals, bills aur cash '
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
        'English, Roman Urdu ya اردو (Urdu script). Main chat mein '
        'Roman Urdu mein hi baat karunga, aap jis zubaan mein '
        'likhein.';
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
        'budgets, savings goals, bills, reports — aur ye sab menu '
        '(☰) aur 5 tabs mein hai. Aapko kuch seekhne ki zaroorat '
        'nahi: jo kaam ho mujhe bol dein, main kar dunga.';
  }
  return null;
}
