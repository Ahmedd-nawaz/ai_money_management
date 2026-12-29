/// UI translation dictionary.
///
/// Keys are the exact source strings used in the app (English or Roman
/// Urdu). Each value is a record of (Roman Urdu, Urdu script). For keys
/// whose source is Roman Urdu, [kRomanToEnglish] provides the English
/// text used in English mode. Brand names (AI Money Management, Google,
/// Easypaisa, JazzCash), PKR, AI, numbers and dates are left unchanged.
const Map<String, (String, String)> kUiTranslations = {
  ' left': (' baqi', ' باقی'),
  '1. On Home, add income and expenses with the + ': (
    '1. Home par + se income aur kharche add karein ',
    '1۔ ہوم پر + سے آمدنی اور اخراجات شامل کریں ',
  ),
  'AI Money Management': ('AI Money Management', 'AI Money Management'),
  'AI assistant': ('AI assistant', 'AI معاون'),
  'AI likh raha hai…': ('AI likh raha hai…', 'AI لکھ رہا ہے…'),
  'Aaj ka hisaab shuru karein dost': (
    'Aaj ka hisaab shuru karein dost',
    'آج کا حساب شروع کریں دوست',
  ),
  'Aap ne kuch likha hai jo abhi save nahi hua. ': (
    'Aap ne kuch likha hai jo abhi save nahi hua. ',
    'آپ نے کچھ لکھا ہے جو ابھی محفوظ نہیں ہوا۔ ',
  ),
  'Ab tak diya': ('Ab tak diya', 'اب تک دیا'),
  'Abhi nahi': ('Abhi nahi', 'ابھی نہیں'),
  'Account deleted. You are in guest mode.': (
    'Account delete ho gaya. Aap guest mode mein hain.',
    'اکاؤنٹ حذف ہو گیا۔ آپ مہمان موڈ میں ہیں۔',
  ),
  'Accounts, transactions, budgets, goals, bills, ': (
    'Accounts, transactions, budgets, goals, bills, ',
    'اکاؤنٹس، لین دین، بجٹ، اہداف، بل، ',
  ),
  'Active': ('Active', 'فعال'),
  'Add a goal with a target amount and date to see the ': (
    'Target raqam aur date ke saath goal add karein taake ',
    'ہدف کی رقم اور تاریخ کے ساتھ گول شامل کریں تاکہ ',
  ),
  'Add bill or recurring income': (
    'Bill ya har dafa aane wali income add karein',
    'بل یا باقاعدہ آمدنی شامل کریں',
  ),
  'Add income or an expense and this report will be ': (
    'Income ya kharcha add karein, ye report ',
    'آمدنی یا خرچ شامل کریں، یہ رپورٹ ',
  ),
  'Add recurring bills or expected income so Home and ': (
    'Har dafa ke bills ya expected income add karein taake Home aur ',
    'باقاعدہ بل یا متوقع آمدنی شامل کریں تاکہ ہوم اور ',
  ),
  'Add the first borrow, lend or repayment above.': (
    'Upar pehla udhar, dena ya wapsi add karein.',
    'اوپر پہلا ادھار، دینا یا واپسی شامل کریں۔',
  ),
  'Add transaction': ('Transaction add karein', 'لین دین شامل کریں'),
  'Add your first transaction': (
    'Apni pehli transaction add karein',
    'اپنا پہلا لین دین شامل کریں',
  ),
  'All local data deleted': (
    'Saara local data delete ho gaya',
    'تمام مقامی ڈیٹا حذف ہو گیا',
  ),
  'Already have an account? Log in': (
    'Pehle se account hai? Log in karein',
    'پہلے سے اکاؤنٹ ہے؟ لاگ ان کریں',
  ),
  'Already saved': ('Pehle se save hai', 'پہلے سے محفوظ ہے'),
  'Amount': ('Raqam', 'رقم'),
  'Applies to': ('Kis par lagoo hai', 'کس پر لاگو ہے'),
  'Archived': ('Archived', 'محفوظ شدہ'),
  'At least 8 characters': ('Kam az kam 8 characters', 'کم از کم 8 حروف'),
  'Available to spend': ('Kharch ke liye available', 'خرچ کے لیے دستیاب'),
  'Back to log in': ('Log in par wapas', 'لاگ ان پر واپس'),
  'Balance trend (30 days)': (
    'Balance ka trend (30 din)',
    'بیلنس کا رجحان (30 دن)',
  ),
  'Balance trend line chart': (
    'Balance trend line chart',
    'بیلنس رجحان لائن چارٹ',
  ),
  'Balances and reports will be recalculated without it. ': (
    'Is ke baghair balances aur reports dobara hisaab honge. ',
    'اس کے بغیر بیلنس اور رپورٹس دوبارہ شمار ہوں گی۔ ',
  ),
  'Banday / muddat': ('Banday / muddat', 'بندے / مدت'),
  'Baqi dena hai': ('Baqi dena hai', 'باقی دینا ہے'),
  'Bill': ('Bill', 'بل'),
  'Bill actions': ('Bill ke options', 'بل کے اختیارات'),
  'Bill overdue hai': ('Bill overdue hai', 'بل واجب الادا ہے'),
  'Bol kar ya likh kar entry add karein, ya apne ': (
    'Bol kar ya likh kar entry add karein, ya apne ',
    'بول کر یا لکھ کر اندراج شامل کریں، یا اپنے ',
  ),
  'Budget performance': ('Budget performance', 'بجٹ کارکردگی'),
  'Budget threshold alerts': ('Budget limit alerts', 'بجٹ حد الرٹس'),
  'Cadence': ('Kitni dafa', 'کتنی بار'),
  'Cancel': ('Cancel', 'منسوخ کریں'),
  'Cancel commitment': ('Commitment cancel karein', 'وعدہ منسوخ کریں'),
  'Carry last month\'s unspent amount into this month': (
    'Pichle mahine ki bachi raqam is mahine mein le aayein',
    'پچھلے مہینے کی بچی رقم اس مہینے میں لے آئیں',
  ),
  'Cash': ('Cash', 'نقد'),
  'Cash hisaab': ('Cash hisaab', 'نقد حساب'),
  'Cash hisaab aur lene/dene khata se prefill hain — ': (
    'Cash hisaab aur lene/dene khata se prefill hain — ',
    'نقد حساب اور لینے/دینے کھاتہ سے پہلے سے بھرے ہیں — ',
  ),
  'Category': ('Category', 'زمرہ'),
  'Category shares appear once expenses are recorded.': (
    'Kharche record hone par category ka hissa nazar aayega.',
    'اخراجات درج ہونے پر زمرے کا حصہ نظر آئے گا۔',
  ),
  'Category spending donut chart: ': (
    'Category kharche ka donut chart: ',
    'زمرہ اخراجات کا ڈونٹ چارٹ: ',
  ),
  'Change email': ('Email badlein', 'ای میل بدلیں'),
  'Change password': ('Password badlein', 'پاس ورڈ بدلیں'),
  'Check your email': ('Apni email check karein', 'اپنی ای میل چیک کریں'),
  'Choose a new password for your account. If this link ': (
    'Apne account ke liye naya password chunein. Agar ye link ',
    'اپنے اکاؤنٹ کے لیے نیا پاس ورڈ منتخب کریں۔ اگر یہ لنک ',
  ),
  'Choose your plan': ('Apna plan chunein', 'اپنا پلان منتخب کریں'),
  'Clear chat': ('Chat saaf karein', 'چیٹ صاف کریں'),
  'Clear search': ('Search saaf karein', 'تلاش صاف کریں'),
  'Close': ('Band karein', 'بند کریں'),
  'Committee ki bari!': ('Committee ki bari!', 'کمیٹی کی باری!'),
  'Committee ki qistein, pot aur apni bari yahan ': (
    'Committee ki qistein, pot aur apni bari yahan ',
    'کمیٹی کی قسطیں، پوٹ اور اپنی باری یہاں ',
  ),
  'Committee name': ('Committee ka naam', 'کمیٹی کا نام'),
  'Committee qist overdue hai': (
    'Committee qist overdue hai',
    'کمیٹی قسط واجب الادا ہے',
  ),
  'Committee qist reminders': (
    'Committee qist reminders',
    'کمیٹی قسط یاد دہانیاں',
  ),
  'Committee, qistein aur linked transactions delete ho jayengi. 30 din tak Trash se wapas aa sakti hai.':
      (
        'Committee, qistein aur linked transactions delete ho jayengi. 30 din tak Trash se wapas aa sakti hai.',
        'کمیٹی، قسطیں اور منسلک لین دین حذف ہو جائیں گے۔ 30 دن تک ٹریش سے واپس آ سکتی ہے۔',
      ),
  'Confirm karein — waqt aa gaya hai': (
    'Confirm karein — waqt aa gaya hai',
    'تصدیق کریں — وقت آ گیا ہے',
  ),
  'Confirm new password': (
    'Naya password confirm karein',
    'نیا پاس ورڈ تصدیق کریں',
  ),
  'Confirm recurring': ('Recurring confirm karein', 'باقاعدہ تصدیق کریں'),
  'Confirm your age': ('Apni umar confirm karein', 'اپنی عمر تصدیق کریں'),
  'Confirm your new email': (
    'Apni nayi email confirm karein',
    'اپنی نئی ای میل تصدیق کریں',
  ),
  'Confirmed bills due': (
    'Confirm shuda bills due hain',
    'تصدیق شدہ بل واجب ہیں',
  ),
  'Connect': ('Connect karein', 'منسلک کریں'),
  'Connected sign-in methods': (
    'Connected sign-in tareeqay',
    'منسلک سائن ان طریقے',
  ),
  'Continue': ('Jaari rakhein', 'جاری رکھیں'),
  'Continue as guest': (
    'Guest ke tor par jaari rakhein',
    'مہمان کے طور پر جاری رکھیں',
  ),
  'Continue with Google': (
    'Google ke saath jaari rakhein',
    'Google کے ساتھ جاری رکھیں',
  ),
  'Core money tracking stays free and your data is always ': (
    'Bunyadi paiso ka hisaab free rahega aur aapka data hamesha ',
    'بنیادی پیسوں کا حساب مفت رہے گا اور آپ کا ڈیٹا ہمیشہ ',
  ),
  'Correcting the category updates budgets and reports': (
    'Category theek karne se budgets aur reports update ho jate hain',
    'زمرہ درست کرنے سے بجٹ اور رپورٹس اپ ڈیٹ ہو جاتی ہیں',
  ),
  'Create a budget in Plan to track performance.': (
    'Performance dekhne ke liye Plan mein budget banayein.',
    'کارکردگی دیکھنے کے لیے پلان میں بجٹ بنائیں۔',
  ),
  'Create account': ('Account banayein', 'اکاؤنٹ بنائیں'),
  'Create an account with email and password. You must ': (
    'Email aur password se account banayein. Aap ko ',
    'ای میل اور پاس ورڈ سے اکاؤنٹ بنائیں۔ آپ کو ',
  ),
  'Create your account': ('Apna account banayein', 'اپنا اکاؤنٹ بنائیں'),
  'Currency': ('Currency', 'کرنسی'),
  'Current balance': ('Maujooda balance', 'موجودہ بیلنس'),
  'Current password': ('Maujooda password', 'موجودہ پاس ورڈ'),
  'Current password verified. Choose a new password.': (
    'Maujooda password confirm ho gaya. Naya password chunein.',
    'موجودہ پاس ورڈ تصدیق ہو گیا۔ نیا پاس ورڈ منتخب کریں۔',
  ),
  'Current plan': ('Maujooda plan', 'موجودہ پلان'),
  'Dark': ('Dark', 'گہرا'),
  'Date': ('Date', 'تاریخ'),
  'Date and time': ('Date aur waqt', 'تاریخ اور وقت'),
  'Date of birth': ('Paidaish ki date', 'پیدائش کی تاریخ'),
  'Delete': ('Delete karein', 'حذف کریں'),
  'Delete account': ('Account delete karein', 'اکاؤنٹ حذف کریں'),
  'Delete budget': ('Budget delete karein', 'بجٹ حذف کریں'),
  'Delete committee': ('Committee delete karein', 'کمیٹی حذف کریں'),
  'Delete entry': ('Entry delete karein', 'اندراج حذف کریں'),
  'Delete forever': ('Hamesha ke liye delete karein', 'ہمیشہ کے لیے حذف کریں'),
  'Delete goal': ('Goal delete karein', 'گول حذف کریں'),
  'Delete kar dein': ('Delete kar dein', 'حذف کر دیں'),
  'Delete ki hui entries wapas': (
    'Delete ki hui entries wapas',
    'حذف کی ہوئی انٹریز واپس',
  ),
  'Delete my account': ('Mera account delete karein', 'میرا اکاؤنٹ حذف کریں'),
  'Delete person': ('Banday ko delete karein', 'بندے کو حذف کریں'),
  'Delete this transaction?': (
    'Ye transaction delete karein?',
    'یہ لین دین حذف کریں؟',
  ),
  'Delete transaction': ('Transaction delete karein', 'لین دین حذف کریں'),
  'Delete your account permanently?': (
    'Apna account hamesha ke liye delete karein?',
    'اپنا اکاؤنٹ ہمیشہ کے لیے حذف کریں؟',
  ),
  'Dene / lene ka hisaab': ('Dene / lene ka hisaab', 'دینے / لینے کا حساب'),
  'Device copy cleared — cloud data ': (
    'Device copy saaf ho gayi — cloud data ',
    'ڈیوائس کاپی صاف ہو گئی — کلاؤڈ ڈیٹا ',
  ),
  'Difference': ('Farq', 'فرق'),
  'Disconnect': ('Disconnect karein', 'منقطع کریں'),
  'Due date hatayein': ('Due date hatayein', 'آخری تاریخ ہٹائیں'),
  'Earned': ('Kamaya', 'کمایا'),
  'Edit': ('Edit karein', 'ترمیم کریں'),
  'Edit committee': ('Committee edit karein', 'کمیٹی میں ترمیم کریں'),
  'Email': ('Email', 'ای میل'),
  'Email and password': ('Email aur password', 'ای میل اور پاس ورڈ'),
  'English': ('English', 'English'),
  'Enter your account email and we will send a link to ': (
    'Apne account ki email likhein, hum link bhejein ge ',
    'اپنے اکاؤنٹ کی ای میل لکھیں، ہم لنک بھیجیں گے ',
  ),
  'Entry save karein?': ('Entry save karein?', 'اندراج محفوظ کریں؟'),
  'Estimate only, based on confirmed bills, expected ': (
    'Sirf andaza hai, confirm bills aur expected ',
    'صرف اندازہ ہے، تصدیق شدہ بلوں اور متوقع ',
  ),
  'Excluded from balances and reports until posted': (
    'Post hone tak balances aur reports mein shamil nahi',
    'پوسٹ ہونے تک بیلنس اور رپورٹس میں شامل نہیں',
  ),
  'Expected amount': ('Expected raqam', 'متوقع رقم'),
  'Expected income': ('Expected income', 'متوقع آمدنی'),
  'Expected income (confirmed)': (
    'Expected income (confirm shuda)',
    'متوقع آمدنی (تصدیق شدہ)',
  ),
  'Expense': ('Kharcha', 'خرچ'),
  'Expenses': ('Kharche', 'اخراجات'),
  'Export my data': ('Mera data export karein', 'میرا ڈیٹا ایکسپورٹ کریں'),
  'File sharing failed, so the export was copied ': (
    'File share nahi hui, is liye export copy kar diya gaya ',
    'فائل شیئر نہیں ہوئی، اس لیے ایکسپورٹ کاپی کر دیا گیا ',
  ),
  'First enter your current password. The new password ': (
    'Pehle maujooda password likhein. Naya password ',
    'پہلے موجودہ پاس ورڈ لکھیں۔ نیا پاس ورڈ ',
  ),
  'For spreadsheets': ('Spreadsheets ke liye', 'اسپریڈ شیٹس کے لیے'),
  'Forgot password?': ('Password bhool gaye?', 'پاس ورڈ بھول گئے؟'),
  'Free plan · prices to be announced': (
    'Free plan · qeematein jald batayi jayengi',
    'مفت پلان · قیمتیں جلد بتائی جائیں گی',
  ),
  'Full JSON backup or transactions CSV, ': (
    'Poora JSON backup ya transactions CSV, ',
    'مکمل JSON بیک اپ یا لین دین CSV، ',
  ),
  'Full backup (JSON)': ('Poora backup (JSON)', 'مکمل بیک اپ (JSON)'),
  'Getting started': ('Shuruaat', 'شروعات'),
  'Goal milestones': ('Goal ke marhalay', 'گول کے مراحل'),
  'Goal name': ('Goal ka naam', 'گول کا نام'),
  'Google': ('Google', 'Google'),
  'Google connected': ('Google connected hai', 'Google منسلک ہے'),
  'Google does not share your date of birth with us. ': (
    'Google aapki paidaish ki date hum se share nahi karta. ',
    'Google آپ کی پیدائش کی تاریخ ہم سے شیئر نہیں کرتا۔ ',
  ),
  'Got it': ('Samajh gaya', 'سمجھ گیا'),
  'Har mahine qist': ('Har mahine qist', 'ہر مہینے قسط'),
  'Help and support': ('Madad aur support', 'مدد اور سپورٹ'),
  'Ho gaya — khata entry ban gayi, balance update ho gaya ✅': (
    'Ho gaya — khata entry ban gayi, balance update ho gaya ✅',
    'ہو گیا — کھاتہ اندراج بن گیا، بیلنس اپ ڈیٹ ہو گیا ✅',
  ),
  'How this is calculated': (
    'Ye hisaab kaise hota hai',
    'یہ حساب کیسے ہوتا ہے',
  ),
  'Income': ('Income', 'آمدنی'),
  'Income and expenses': ('Income aur kharche', 'آمدنی اور اخراجات'),
  'Is mahine aapki committee ki bari hai 🎉': (
    'Is mahine aapki committee ki bari hai 🎉',
    'اس مہینے آپ کی کمیٹی کی باری ہے 🎉',
  ),
  'It may have been deleted.': (
    'Shayad ye delete ho chuka hai.',
    'شاید یہ حذف ہو چکا ہے۔',
  ),
  'Jis date ko paise wapas karne hain, us se pehle yaad dilayenge': (
    'Jis date ko paise wapas karne hain, us se pehle yaad dilayenge',
    'جس تاریخ کو پیسے واپس کرنے ہیں، اس سے پہلے یاد دلائیں گے',
  ),
  'Keep editing': ('Edit jaari rakhein', 'ترمیم جاری رکھیں'),
  'Kept aside in available-to-spend: ': (
    'Kharch ke liye available mein alag rakha: ',
    'خرچ کے لیے دستیاب میں الگ رکھا: ',
  ),
  'Khata entry deleted': (
    'Khata entry delete ho gayi',
    'کھاتہ اندراج حذف ہو گیا',
  ),
  'Khata · Committee · Zakat': (
    'Khata · Committee · Zakat',
    'کھاتہ · کمیٹی · زکوٰۃ',
  ),
  'Kisi se paise liye ya kisi ko diye — yahan hisaab ': (
    'Kisi se paise liye ya kisi ko diye — yahan hisaab ',
    'کسی سے پیسے لیے یا کسی کو دیے — یہاں حساب ',
  ),
  'Kul zakatable maal': ('Kul zakatable maal', 'کل قابلِ زکوٰۃ مال'),
  'Light': ('Light', 'ہلکا'),
  'Loading': ('Load ho raha hai', 'لوڈ ہو رہا ہے'),
  'Log in': ('Log in karein', 'لاگ ان کریں'),
  'Log in with your email account. Guest mode also works ': (
    'Apne email account se log in karein. Guest mode bhi chalta hai ',
    'اپنے ای میل اکاؤنٹ سے لاگ ان کریں۔ مہمان موڈ بھی چلتا ہے ',
  ),
  'Manage subscription': ('Subscription manage karein', 'سبسکرپشن منظم کریں'),
  'Mark paid': ('Mark paid (de diye)', 'ادا شدہ نشان لگائیں'),
  'Menu (☰) → Committee / BC se edit kar lein, dost!': (
    'Menu (☰) → Committee / BC se edit kar lein, dost!',
    'مینو (☰) ← کمیٹی / BC سے ترمیم کر لیں، دوست!',
  ),
  'Meri bari': ('Meri bari', 'میری باری'),
  'Meri bari (month number)': (
    'Meri bari (month number)',
    'میری باری (مہینے کا نمبر)',
  ),
  'Message…': ('Message…', 'پیغام…'),
  'Money outside tracked accounts: ': (
    'Tracked accounts se bahar ke paise: ',
    'ٹریک شدہ اکاؤنٹس سے باہر کے پیسے: ',
  ),
  'Month over month': ('Mahina ba mahina', 'مہینہ بہ مہینہ'),
  'Monthly': ('Har mahine', 'ماہانہ'),
  'Monthly amount': ('Mahine ki raqam', 'ماہانہ رقم'),
  'Monthly qist': ('Monthly qist', 'ماہانہ قسط'),
  'Muddat bandon ke barabar mahine hogi; pot = banday × qist.': (
    'Muddat bandon ke barabar mahine hogi; pot = banday × qist.',
    'مدت بندوں کے برابر مہینے ہوگی؛ پوٹ = بندے × قسط۔',
  ),
  'Name': ('Naam', 'نام'),
  'Name / merchant': ('Naam / merchant', 'نام / دکان دار'),
  'Name, category or note': ('Naam, category ya note', 'نام، زمرہ یا نوٹ'),
  'Net maal nisab se kam hai — is hisaab par zakat nahi banti.': (
    'Net maal nisab se kam hai — is hisaab par zakat nahi banti.',
    'خالص مال نصاب سے کم ہے — اس حساب پر زکوٰۃ نہیں بنتی۔',
  ),
  'New email': ('Nayi email', 'نئی ای میل'),
  'New here? Create account': (
    'Naye hain? Account banayein',
    'نئے ہیں؟ اکاؤنٹ بنائیں',
  ),
  'New password': ('Naya password', 'نیا پاس ورڈ'),
  'Next due date': ('Agli due date', 'اگلی آخری تاریخ'),
  'Nisab (sona 87.48g / chandi 612.36g) par 2.5%. ': (
    'Nisab (sona 87.48g / chandi 612.36g) par 2.5%. ',
    'نصاب (سونا 87.48g / چاندی 612.36g) پر 2.5%۔ ',
  ),
  'Nisab par 2.5% hisaab': ('Nisab par 2.5% hisaab', 'نصاب پر 2.5% حساب'),
  'Nisab: Chandi 612.36g': ('Nisab: Chandi 612.36g', 'نصاب: چاندی 612.36g'),
  'Nisab: Sona 87.48g': ('Nisab: Sona 87.48g', 'نصاب: سونا 87.48g'),
  'No account to delete': (
    'Delete karne ke liye koi account nahi',
    'حذف کرنے کے لیے کوئی اکاؤنٹ نہیں',
  ),
  'No balance history yet': (
    'Abhi balance ki history nahi',
    'ابھی بیلنس کی تاریخ نہیں',
  ),
  'No bills tracked yet': (
    'Abhi koi bill track nahi',
    'ابھی کوئی بل ٹریک نہیں',
  ),
  'No budget yet': ('Abhi budget nahi', 'ابھی بجٹ نہیں'),
  'No budgets yet': ('Abhi budgets nahi', 'ابھی بجٹ نہیں'),
  'No committee yet': ('Abhi committee nahi', 'ابھی کمیٹی نہیں'),
  'No email yet? Check spam or promotions. Links expire, ': (
    'Email abhi nahi aayi? Spam ya promotions check karein. Links expire ho jate hain, ',
    'ای میل ابھی نہیں آئی؟ اسپام یا پروموشنز چیک کریں۔ لنکس ختم ہو جاتے ہیں، ',
  ),
  'No entries yet': ('Abhi koi entry nahi', 'ابھی کوئی اندراج نہیں'),
  'No merchant spending yet': (
    'Abhi merchant par kharcha nahi',
    'ابھی دکان دار پر خرچ نہیں',
  ),
  'No savings goals yet': ('Abhi savings goals nahi', 'ابھی بچت کے اہداف نہیں'),
  'No spending this month': ('Is mahine kharcha nahi', 'اس مہینے خرچ نہیں'),
  'No transactions yet': ('Abhi transactions nahi', 'ابھی لین دین نہیں'),
  'No udhar yet': ('No udhar yet', 'ابھی ادھار نہیں'),
  'None due in 30 days': (
    '30 din mein kuch due nahi',
    '30 دن میں کچھ واجب نہیں',
  ),
  'Note (optional)': ('Note (optional)', 'نوٹ (اختیاری)'),
  'One last step': ('Ek aakhri step', 'ایک آخری مرحلہ'),
  'Only your recorded data is used. Pending transactions and ': (
    'Sirf aapka record kiya data use hota hai. Pending transactions aur ',
    'صرف آپ کا درج شدہ ڈیٹا استعمال ہوتا ہے۔ زیر التوا لین دین اور ',
  ),
  'Opening balance': ('Shuru ka balance', 'ابتدائی بیلنس'),
  'Organizer': ('Organizer', 'منتظم'),
  'Organizer name (optional)': (
    'Organizer ka naam (optional)',
    'منتظم کا نام (اختیاری)',
  ),
  'Overall spending': ('Kul kharcha', 'کل خرچ'),
  'PKR ': ('PKR ', 'PKR '),
  'Password': ('Password', 'پاس ورڈ'),
  'Paused': ('Ruka hua', 'رکا ہوا'),
  'Payment day of month': ('Mahine ka payment din', 'مہینے کا ادائیگی دن'),
  'Pending': ('Pending', 'زیر التوا'),
  'Permanently deletes your account and all ': (
    'Aapka account aur saara ',
    'آپ کا اکاؤنٹ اور سارا ',
  ),
  'Person name': ('Banday ka naam', 'بندے کا نام'),
  'Person name and an amount greater than ': (
    'Banday ka naam aur raqam is se zyada ',
    'بندے کا نام اور رقم اس سے زیادہ ',
  ),
  'Plan tab mein ja kar goal/budget/bill edit ': (
    'Plan tab mein ja kar goal/budget/bill edit ',
    'پلان ٹیب میں جا کر گول/بجٹ/بل میں ترمیم ',
  ),
  'Plans': ('Plans', 'پلانز'),
  'Plans and Premium': ('Plans aur Premium', 'پلانز اور پریمیم'),
  'Pot (kul raqam)': ('Pot (kul raqam)', 'پوٹ (کل رقم)'),
  'Pot mil chuka hai': ('Pot mil chuka hai', 'پوٹ مل چکا ہے'),
  'Privacy and AI data use': (
    'Privacy aur AI data ka istemal',
    'رازداری اور AI ڈیٹا کا استعمال',
  ),
  'Projected balance (estimate)': (
    'Expected balance (andaza)',
    'متوقع بیلنس (اندازہ)',
  ),
  'Qarz minus kar ke (net)': (
    'Qarz minus kar ke (net)',
    'قرض منہا کر کے (خالص)',
  ),
  'Qist aur apni bari se pehle yaad dilayenge': (
    'Qist aur apni bari se pehle yaad dilayenge',
    'قسط اور اپنی باری سے پہلے یاد دلائیں گے',
  ),
  'Qist aur pot savings ki tarah hain — income/kharcha reports mein nahi aate, sirf account balance badalta hai.':
      (
        'Qist aur pot savings ki tarah hain — income/kharcha reports mein nahi aate, sirf account balance badalta hai.',
        'قسط اور پوٹ بچت کی طرح ہیں — آمدنی/خرچ رپورٹس میں نہیں آتے، صرف اکاؤنٹ بیلنس بدلتا ہے۔',
      ),
  'Qist de di': ('Qist de di', 'قسط دے دی'),
  'Qistein, pot aur apni bari': (
    'Qistein, pot aur apni bari',
    'قسطیں، پوٹ اور اپنی باری',
  ),
  'Quiet hours': ('Khamoshi ke ghante', 'خاموشی کے گھنٹے'),
  'Refund': ('Refund', 'رقم واپسی'),
  'Reminders is phone par aayenge — bill due hone se ': (
    'Reminders is phone par aayenge — bill due hone se ',
    'یاد دہانیاں اس فون پر آئیں گی — بل واجب ہونے سے ',
  ),
  'Reset password': ('Password reset karein', 'پاس ورڈ ری سیٹ کریں'),
  'Restore': ('Wapas layein', 'بحال کریں'),
  'Restore kar diya ✅': ('Restore kar diya ✅', 'بحال کر دیا ✅'),
  'Restore purchases': ('Purchases wapas layein', 'خریداری بحال کریں'),
  'Rollover': ('Agay le jayein', 'آگے لے جائیں'),
  'Roman Urdu': ('Roman Urdu', 'Roman Urdu'),
  'Saari khata entries aur unki linked transactions ': (
    'Saari khata entries aur unki linked transactions ',
    'تمام کھاتہ اندراجات اور ان کے منسلک لین دین ',
  ),
  'Safety buffer': ('Safety buffer', 'حفاظتی بفر'),
  'Same period last month': (
    'Pichle mahine ka yehi waqt',
    'پچھلے مہینے کا یہی وقت',
  ),
  'Save': ('Save karein', 'محفوظ کریں'),
  'Save budget': ('Budget save karein', 'بجٹ محفوظ کریں'),
  'Save calculation': ('Hisaab save karein', 'حساب محفوظ کریں'),
  'Save changes': ('Tabdeeliyan save karein', 'تبدیلیاں محفوظ کریں'),
  'Save entry': ('Entry save karein', 'اندراج محفوظ کریں'),
  'Save goal': ('Goal save karein', 'گول محفوظ کریں'),
  'Savings goal pace': ('Savings goal ki raftaar', 'بچت گول کی رفتار'),
  'Savings goal pace (this month)': (
    'Savings goal ki raftaar (is mahine)',
    'بچت گول کی رفتار (اس مہینے)',
  ),
  'Search transactions': ('Transactions search karein', 'لین دین تلاش کریں'),
  'Select date': ('Date chunein', 'تاریخ منتخب کریں'),
  'Select date of birth': (
    'Paidaish ki date chunein',
    'پیدائش کی تاریخ منتخب کریں',
  ),
  'Select your date of birth': (
    'Apni paidaish ki date chunein',
    'اپنی پیدائش کی تاریخ منتخب کریں',
  ),
  'Send': ('Bhejein', 'بھیجیں'),
  'Send confirmation link': ('Confirmation link bhejein', 'تصدیقی لنک بھیجیں'),
  'Send reset link': ('Reset link bhejein', 'ری سیٹ لنک بھیجیں'),
  'Set an overall or category budget and progress is ': (
    'Kul ya category budget set karein, progress ',
    'کل یا زمرہ بجٹ مقرر کریں، پیش رفت ',
  ),
  'Set new password': ('Naya password set karein', 'نیا پاس ورڈ مقرر کریں'),
  'Sign out': ('Sign out karein', 'سائن آؤٹ کریں'),
  'Sign out instead': (
    'Is ki jagah sign out karein',
    'اس کی جگہ سائن آؤٹ کریں',
  ),
  'Sign-out not connected yet': (
    'Sign-out abhi connected nahi',
    'سائن آؤٹ ابھی منسلک نہیں',
  ),
  'Sirf cash ka hisaab hai — bank, Easypaisa ya ': (
    'Sirf cash ka hisaab hai — bank, Easypaisa ya ',
    'صرف نقد کا حساب ہے — بینک، Easypaisa یا ',
  ),
  'Something went wrong': ('Kuch ghalat ho gaya', 'کچھ غلط ہو گیا'),
  'Spending by category (this month)': (
    'Category ke hisaab se kharcha (is mahine)',
    'زمرے کے حساب سے خرچ (اس مہینے)',
  ),
  'Spent (net of refunds)': (
    'Kharch kiya (refunds minus kar ke)',
    'خرچ کیا (رقم واپسی منہا کر کے)',
  ),
  'Spent so far this month': (
    'Is mahine ab tak kharch kiya',
    'اس مہینے اب تک خرچ کیا',
  ),
  'Start month': ('Shuru ka mahina', 'شروع کا مہینہ'),
  'Starting balance': ('Shuru ka balance', 'ابتدائی بیلنس'),
  'Sync now': ('Abhi sync karein', 'ابھی ہم آہنگ کریں'),
  'System': ('System', 'سسٹم'),
  'Tags (optional, comma separated)': (
    'Tags (optional, comma se alag)',
    'ٹیگز (اختیاری، کوما سے الگ)',
  ),
  'Target amount': ('Target raqam', 'ہدف کی رقم'),
  'Target date': ('Target date', 'ہدف کی تاریخ'),
  'The trend is reconstructed from your recorded ': (
    'Trend aapke record kiye hue ',
    'رجحان آپ کے درج شدہ ',
  ),
  'This app is for adults aged 18 or older, so we have ': (
    'Ye app 18 saal ya zyada umar walon ke liye hai, is liye hum ne ',
    'یہ ایپ 18 سال یا زیادہ عمر والوں کے لیے ہے، اس لیے ہم نے ',
  ),
  'This committee was removed.': (
    'Ye committee hata di gayi.',
    'یہ کمیٹی ہٹا دی گئی۔',
  ),
  'This estimate goes below zero. The confirmed ': (
    'Ye andaza zero se neeche jata hai. Confirm shuda ',
    'یہ اندازہ صفر سے نیچے جاتا ہے۔ تصدیق شدہ ',
  ),
  'This month': ('Is mahine', 'اس مہینے'),
  'This person was removed.': (
    'Ye banda hata diya gaya.',
    'یہ بندہ ہٹا دیا گیا۔',
  ),
  'This sign-in method arrives in a later phase. Google ': (
    'Ye sign-in tareeqa baad wale phase mein aayega. Google ',
    'یہ سائن ان طریقہ بعد والے مرحلے میں آئے گا۔ Google ',
  ),
  'Top merchants (this month)': (
    'Sab se zyada kharcha wale merchants (is mahine)',
    'سب سے زیادہ خرچ والے دکان دار (اس مہینے)',
  ),
  'Total balance (included accounts)': (
    'Kul balance (shamil accounts)',
    'کل بیلنس (شامل اکاؤنٹس)',
  ),
  'Total banday (members)': ('Total banday (members)', 'کل بندے (اراکین)'),
  'Total dene hain': ('Total dene hain', 'کل دینے ہیں'),
  'Total lene hain': ('Total lene hain', 'کل لینے ہیں'),
  'Transaction': ('Transaction', 'لین دین'),
  'Transaction deleted': ('Transaction delete ho gayi', 'لین دین حذف ہو گیا'),
  'Transaction not found': ('Transaction nahi mili', 'لین دین نہیں ملا'),
  'Transaction saved': ('Transaction save ho gayi', 'لین دین محفوظ ہو گیا'),
  'Transactions (CSV)': ('Transactions (CSV)', 'لین دین (CSV)'),
  'Transfer': ('Transfer', 'منتقلی'),
  'Trash (30 days)': ('Trash (30 din)', 'ٹریش (30 دن)'),
  'Trash khaali hai. Delete ki hui cheezein 30 din tak ': (
    'Trash khaali hai. Delete ki hui cheezein 30 din tak ',
    'ٹریش خالی ہے۔ حذف کی ہوئی چیزیں 30 دن تک ',
  ),
  'Type': ('Qisam', 'قسم'),
  'Type DELETE to confirm': (
    'Confirm karne ke liye DELETE likhein',
    'تصدیق کے لیے DELETE لکھیں',
  ),
  'Udhar khata due reminders': (
    'Udhar khata due reminders',
    'ادھار کھاتہ واجب یاد دہانیاں',
  ),
  'Udhar overdue hai': ('Udhar overdue hai', 'ادھار واجب الادا ہے'),
  'Udhar wapsi yaad dehani': (
    'Udhar wapsi yaad dehani',
    'ادھار واپسی یاد دہانی',
  ),
  'Understand where your money goes, plan bills and goals, ': (
    'Samjhein paisa kahan jata hai, bills aur goals plan karein, ',
    'سمجھیں پیسہ کہاں جاتا ہے، بل اور اہداف منصوبہ بنائیں، ',
  ),
  'Undo': ('Wapas karein', 'واپس کریں'),
  'Undo qist': ('Undo qist', 'قسط واپس کریں'),
  'Upcoming bill reminders': (
    'Aane wale bill reminders',
    'آنے والے بل یاد دہانیاں',
  ),
  'Upcoming bills may exceed what is available': (
    'Aane wale bills available raqam se zyada ho sakte hain',
    'آنے والے بل دستیاب رقم سے زیادہ ہو سکتے ہیں',
  ),
  'Upcoming entry cancel kar di': (
    'Upcoming entry cancel kar di',
    'آنے والا اندراج منسوخ کر دیا',
  ),
  'Upcoming entry delete kar di': (
    'Upcoming entry delete kar di',
    'آنے والا اندراج حذف کر دیا',
  ),
  'Update password': ('Password update karein', 'پاس ورڈ اپ ڈیٹ کریں'),
  'Used only to confirm you are 18 or older. ': (
    'Sirf ye confirm karne ke liye ke aap 18 ya zyada hain. ',
    'صرف یہ تصدیق کرنے کے لیے کہ آپ 18 یا زیادہ ہیں۔ ',
  ),
  'Verify your email': ('Apni email verify karein', 'اپنی ای میل تصدیق کریں'),
  'Wapsi ki date (due date, optional)': (
    'Wapsi ki date (due date, optional)',
    'واپسی کی تاریخ (آخری تاریخ، اختیاری)',
  ),
  'Weekly': ('Har haftay', 'ہفتہ وار'),
  'Welcome back': ('Wapas khush aamdeed', 'واپس خوش آمدید'),
  'When billing launches: exact price, billing period, ': (
    'Jab billing shuru hogi: sahi qeemat, billing muddat, ',
    'جب بلنگ شروع ہوگی: درست قیمت، بلنگ مدت، ',
  ),
  'Ye AI financial adviser nahi hai, sirf aapki madad ': (
    'Ye AI financial adviser nahi hai, sirf aapki madad ',
    'یہ AI مالی مشیر نہیں ہے، صرف آپ کی مدد ',
  ),
  'Yearly': ('Har saal', 'سالانہ'),
  'You are in guest mode. Guest data can be ': (
    'Aap guest mode mein hain. Guest data ',
    'آپ مہمان موڈ میں ہیں۔ مہمان ڈیٹا ',
  ),
  'You are on track this month': (
    'Aap is mahine sahi raaste par hain',
    'آپ اس مہینے درست راستے پر ہیں',
  ),
  'You must be 18 or older': (
    'Aapki umar 18 ya zyada honi chahiye',
    'آپ کی عمر 18 یا زیادہ ہونی چاہیے',
  ),
  'Your largest merchants will be listed here.': (
    'Aapke sab se bade merchants yahan nazar aayenge.',
    'آپ کے سب سے بڑے دکان دار یہاں نظر آئیں گے۔',
  ),
  'Your latest income and spending will appear here.': (
    'Aapki taaza income aur kharcha yahan nazar aayega.',
    'آپ کی تازہ آمدنی اور خرچ یہاں نظر آئے گا۔',
  ),
  'Your records only — no passwords or keys. The file ': (
    'Sirf aapke records — koi password ya key nahi. File ',
    'صرف آپ کے ریکارڈ — کوئی پاس ورڈ یا کلید نہیں۔ فائل ',
  ),
  'Your safety buffer': ('Aapka safety buffer', 'آپ کا حفاظتی بفر'),
  'Zakat anniversary': ('Zakat ki saalgirah', 'زکوٰۃ کی سالگرہ'),
  'Zakat anniversary (reminder)': (
    'Zakat ki saalgirah (reminder)',
    'زکوٰۃ کی سالگرہ (یاد دہانی)',
  ),
  'Zakat banti hai': ('Zakat banti hai', 'زکوٰۃ بنتی ہے'),
  'Zakat banti hai (2.5%)': ('Zakat banti hai (2.5%)', 'زکوٰۃ بنتی ہے (2.5%)'),
  'Zakat hisaab save kar liya ✅': (
    'Zakat hisaab save kar liya ✅',
    'زکوٰۃ حساب محفوظ کر لیا ✅',
  ),
  'Zakat ka hisaab karein': ('Zakat ka hisaab karein', 'زکوٰۃ کا حساب کریں'),
  'Zakat ka waqt qareeb hai': (
    'Zakat ka waqt qareeb hai',
    'زکوٰۃ کا وقت قریب ہے',
  ),
  'Zakat tab farz hoti hai jab maal nisab par ya us se zyada ': (
    'Zakat tab farz hoti hai jab maal nisab par ya us se zyada ',
    'زکوٰۃ تب فرض ہوتی ہے جب مال نصاب پر یا اس سے زیادہ ',
  ),
  'Zakatable maal': ('Zakatable maal', 'قابلِ زکوٰۃ مال'),
  'Zakatable maal (aakhri hisaab)': (
    'Zakatable maal (aakhri hisaab)',
    'قابلِ زکوٰۃ مال (آخری حساب)',
  ),
  'e.g. Ahmed': ('maslan Ahmed', 'مثلاً Ahmed'),
  'or': ('ya', 'یا'),
  'Delete {name}?': ('{name} delete kar dein?', '{name} حذف کریں؟'),
  '{provider} not connected yet': (
    '{provider} abhi connect nahi hai',
    '{provider} ابھی منسلک نہیں ہے',
  ),
  'Signed in as {email}': (
    '{email} se sign in ho gaya',
    '{email} سے سائن ان ہو گیا',
  ),
  'Export ready: {file}': (
    'Export tayyar hai: {file}',
    'ایکسپورٹ تیار ہے: {file}',
  ),
  'Choose {plan}': ('{plan} chunein', '{plan} منتخب کریں'),
  'Due {date}': ('Due {date}', 'واجب {date}'),
  'Confirmed bills due in 30 days ({count})': (
    '30 din mein due pakkay bill ({count})',
    '۳۰ دن میں واجب پکے بل ({count})',
  ),
  'No activity {period}': (
    '{period} koi activity nahi',
    '{period} کوئی سرگرمی نہیں',
  ),
  'Nisab ({basis})': ('Nisab ({basis})', 'نصاب ({basis})'),
  '{title} budget is over for this month': (
    '{title} budget is mahine khatam ho gaya',
    '{title} بجٹ اس مہینے ختم ہو گیا',
  ),
  '{category} is your largest category this month': (
    '{category} is mahine sab se bari category hai',
    '{category} اس مہینے سب سے بڑی کیٹیگری ہے',
  ),
  'Good morning, {name} 👋': (
    'Subah bakhair, {name} 👋',
    'صبح بخیر، {name} 👋',
  ),
  'Assalamualaikum, {name} 👋': (
    'Assalamualaikum, {name} 👋',
    'السلام علیکم، {name} 👋',
  ),
  'Good evening, {name} 👋': (
    'Shaam bakhair, {name} 👋',
    'شام بخیر، {name} 👋',
  ),
  'Pay {name} {amount} {when}': (
    '{name} ko {amount} dene hain, {when}',
    '{name} کو {amount} دینے ہیں، {when}',
  ),
  'Receive {amount} from {name} {when}': (
    '{name} se {amount} lene hain, {when}',
    '{name} سے {amount} لینے ہیں، {when}',
  ),
  'tomorrow': ('kal', 'کل'),
  'day after tomorrow': ('parso', 'پرسوں'),
  'I will remind you in time, do not worry.': (
    'Waqt par yaad dila dunga, fikar na karein.',
    'وقت پر یاد دلا دوں گا، فکر نہ کریں۔',
  ),
  'The {name} pot of {amount} is coming your way.': (
    '{name} ka pot {amount} milne wala hai.',
    '{name} کا پوٹ {amount} ملنے والا ہے۔',
  ),
  '{name} qist {amount}': ('{name} ki qist {amount}', '{name} کی قسط {amount}'),
  '{name} is only {amount} away 🎯': (
    '{name} sirf {amount} door hai 🎯',
    '{name} صرف {amount} دور ہے 🎯',
  ),
  'A little more and the goal is complete.': (
    'Thora sa aur, hadaf mukammal ho jayega.',
    'تھوڑا سا اور، ہدف مکمل ہو جائے گا۔',
  ),
  'Spent {amount} so far this month': (
    'Is mahine ab tak {amount} kharch',
    'اس مہینے اب تک {amount} خرچ',
  ),
  'Ask the AI "where did this month\'s money go?"': (
    'AI se poochhein "is mahine kharch kahan gaya?"',
    'AI سے پوچھیں "اس مہینے خرچ کہاں گیا؟"',
  ),
  'Most on {category} ({amount}). Details are in Insights.': (
    'Sab se zyada {category} par ({amount}). Tafseel Insights mein hai.',
    'سب سے زیادہ {category} پر ({amount})۔ تفصیل جائزہ میں ہے۔',
  ),
  'Tap the AI button and just say — "500 ka khana khaya" — I will add the entry myself.':
      (
        'AI button dabaa kar bas bol dein — "500 ka khana khaya" — entry main khud add kar dunga.',
        'AI بٹن دبا کر بس بول دیں — "500 ka khana khaya" — اندراج میں خود شامل کر دوں گا۔',
      ),
  'Bill due tomorrow': ('Bill kal due hai', 'بل کل واجب ہے'),
  'Bill due today': ('Bill aaj due hai', 'بل آج واجب ہے'),
  '{name} — {amount} is due tomorrow ({date}).': (
    '{name} — {amount} kal ({date}) due hai.',
    '{name} — {amount} کل ({date}) واجب ہے۔',
  ),
  '{name} — {amount} is due today.': (
    '{name} — {amount} aaj due hai.',
    '{name} — {amount} آج واجب ہے۔',
  ),
  '{name} — {amount} was due on {date}. Mark it paid.': (
    '{name} — {amount} {date} ko due tha. Pay kar k mark kar dein.',
    '{name} — {amount} {date} کو واجب تھا۔ ادا کر کے نشان لگائیں۔',
  ),
  'Tomorrow ({date}) you have to pay {name} {amount}.': (
    'Kal ({date}) {name} k {amount} dene hain.',
    'کل ({date}) {name} کے {amount} دینے ہیں۔',
  ),
  'Tomorrow ({date}) you have to receive {amount} from {name}.': (
    'Kal ({date}) {name} se {amount} lene hain.',
    'کل ({date}) {name} سے {amount} لینے ہیں۔',
  ),
  'Today you have to pay {name} {amount}.': (
    'Aaj {name} k {amount} dene hain.',
    'آج {name} کے {amount} دینے ہیں۔',
  ),
  'Today you have to receive {amount} from {name}.': (
    'Aaj {name} se {amount} lene hain.',
    'آج {name} سے {amount} لینے ہیں۔',
  ),
  'You had to pay {name} {amount} on {date} — it is overdue.': (
    '{name} k {amount} {date} ko dene thay — overdue hai.',
    '{name} کے {amount} {date} کو دینے تھے — تاخیر ہو گئی ہے۔',
  ),
  'You had to receive {amount} from {name} on {date} — it is overdue.': (
    '{name} se {amount} {date} ko lene thay — overdue hai.',
    '{name} سے {amount} {date} کو لینے تھے — تاخیر ہو گئی ہے۔',
  ),
  'Tomorrow you pay {name} {amount}, friend 💸': (
    '{name} ko kal {amount} dene hain dost 💸',
    '{name} کو کل {amount} دینے ہیں دوست 💸',
  ),
  'Tomorrow you receive {amount} from {name}, friend': (
    '{name} se kal {amount} lene hain dost',
    '{name} سے کل {amount} لینے ہیں دوست',
  ),
  'You have to pay {name} {amount} — do not forget, friend. Tap Mark paid here and I will update your records.':
      (
        '{name} ko {amount} dene hain — bhoolna mat dost, de diye to yahin se Mark paid kar dein, hisaab main update kar dunga.',
        '{name} کو {amount} دینے ہیں — بھولنا مت دوست، دے دیے تو یہیں سے ادا شدہ نشان لگا دیں، حساب میں اپڈیٹ کر دوں گا۔',
      ),
  'You have to receive {amount} from {name} — confirm here when it arrives and I will update your records.':
      (
        '{name} se {amount} lene hain — mil jayein to yahin se confirm kar dein, hisaab main update kar dunga.',
        '{name} سے {amount} لینے ہیں — مل جائیں تو یہیں سے تصدیق کر دیں، حساب میں اپڈیٹ کر دوں گا۔',
      ),
  'You had to pay {name} {amount}, friend': (
    '{name} ko {amount} dene thay dost',
    '{name} کو {amount} دینے تھے دوست',
  ),
  'You had to receive {amount} from {name}, friend': (
    '{name} se {amount} lene thay dost',
    '{name} سے {amount} لینے تھے دوست',
  ),
  'Paid it? Confirm in one tap and your records are clear.': (
    'De diye? Ek tap mein confirm kar dein, hisaab saaf ho jayega.',
    'دے دیے؟ ایک ٹیپ میں تصدیق کر دیں، حساب صاف ہو جائے گا۔',
  ),
  'Received it? Confirm in one tap and your records are clear.': (
    'Mil gaye? Ek tap mein confirm kar dein, hisaab saaf ho jayega.',
    'مل گئے؟ ایک ٹیپ میں تصدیق کر دیں، حساب صاف ہو جائے گا۔',
  ),
  'Committee qist tomorrow': ('Committee qist kal hai', 'کمیٹی قسط کل ہے'),
  'Committee qist today': ('Committee qist aaj hai', 'کمیٹی قسط آج ہے'),
  '{name} month {month} instalment {amount} is due {when}.': (
    '{name} month {month} qist {amount} {when} deni hai.',
    '{name} مہینہ {month} قسط {amount} {when} دینی ہے۔',
  ),
  'tomorrow ({date})': ('kal ({date})', 'کل ({date})'),
  'today': ('aaj', 'آج'),
  '{name} month {month} instalment {amount} was due on {date}.': (
    '{name} month {month} qist {amount} {date} ko deni thi.',
    '{name} مہینہ {month} قسط {amount} {date} کو دینی تھی۔',
  ),
  'Tomorrow ({date}) is your turn in {name} — you will receive the pot {amount}.':
      (
        'Kal ({date}) {name} mein aapki bari hai — pot {amount} milega.',
        'کل ({date}) {name} میں آپ کی باری ہے — پوٹ {amount} ملے گا۔',
      ),
  'Today is your turn in {name} — you will receive the pot {amount}.': (
    'Aaj {name} mein aapki bari hai — pot {amount} milega.',
    'آج {name} میں آپ کی باری ہے — پوٹ {amount} ملے گا۔',
  ),
  'Tomorrow ({date}) is your zakat anniversary — calculate it in the calculator.':
      (
        'Kal ({date}) aapki zakat anniversary hai — calculator se hisaab kar lein.',
        'کل ({date}) آپ کی زکوٰۃ سالگرہ ہے — کیلکولیٹر سے حساب کر لیں۔',
      ),
  'Today is your zakat anniversary — calculate it in the calculator.': (
    'Aaj aapki zakat anniversary hai — calculator se hisaab kar lein.',
    'آج آپ کی زکوٰۃ سالگرہ ہے — کیلکولیٹر سے حساب کر لیں۔',
  ),
  'Budget finished': ('Budget khatam ho gaya', 'بجٹ ختم ہو گیا'),
  'Budget 80% used': ('Budget 80% use ho gaya', 'بجٹ ۸۰٪ استعمال ہو گیا'),
  'Goal {pct}% complete': (
    'Goal {pct}% complete ho gaya',
    'ہدف {pct}٪ مکمل ہو گیا',
  ),
  'Borrowed (udhar liye)': ('Udhar liye', 'ادھار لیے'),
  'Lent (udhar diye)': ('Udhar diye', 'ادھار دیے'),
  'Repaid (wapas kiye)': ('Wapas kiye', 'واپس کیے'),
  'Repayment received (wapas milay)': ('Wapas milay', 'واپس ملے'),
  'Checking': ('Checking', 'چیکنگ'),
  'Savings': ('Bachat', 'بچت'),
  'Credit card': ('Credit card', 'کریڈٹ کارڈ'),
  'Mobile wallet': ('Mobile wallet', 'موبائل والیٹ'),
  'This week': ('Is haftay', 'اس ہفتے'),
  'This year': ('Is saal', 'اس سال'),
  'Enter your date of birth': (
    'Apni tareekh-e-paidaish likhein',
    'اپنی تاریخ پیدائش لکھیں',
  ),
  'Enter a valid date of birth': (
    'Sahi tareekh-e-paidaish likhein',
    'صحیح تاریخ پیدائش لکھیں',
  ),
  'You must be 18 or older to create an account.': (
    'Account banane ke liye umar 18 ya zyada honi chahiye.',
    'اکاؤنٹ بنانے کے لیے عمر ۱۸ یا زیادہ ہونی چاہیے۔',
  ),
  'Enter your name': ('Apna naam likhein', 'اپنا نام لکھیں'),
  'Enter your full name': ('Apna poora naam likhein', 'اپنا پورا نام لکھیں'),
  'Food & Dining': ('Khana peena', 'کھانا پینا'),
  'Groceries': ('Rashan', 'راشن'),
  'Transport': ('Safar / transport', 'سفر / ٹرانسپورٹ'),
  'Rent & Home': ('Kiraya aur ghar', 'کرایہ اور گھر'),
  'Bills & Utilities': ('Bill aur utilities', 'بل اور یوٹیلیٹیز'),
  'Shopping': ('Shopping', 'خریداری'),
  'Health': ('Sehat', 'صحت'),
  'Education': ('Taleem', 'تعلیم'),
  'Entertainment': ('Tafreeh', 'تفریح'),
  'Travel': ('Safar', 'سفر'),
  'Salary': ('Tankhwa', 'تنخواہ'),
  'Business': ('Karobar', 'کاروبار'),
  'Other': ('Doosra', 'دوسرا'),
  'Add expense': ('Kharch add karein', 'خرچ شامل کریں'),
  'Add income': ('Aamdani add karein', 'آمدنی شامل کریں'),
  'Add refund': ('Refund add karein', 'رقم واپسی شامل کریں'),
  'Budgets, goals, bills and cash flow': (
    'Budget, hadaf, bill aur cash flow',
    'بجٹ، اہداف، بل اور کیش فلو',
  ),
  'Did you pay {name} {amount}?': (
    '{name} ko {amount} de diye?',
    '{name} کو {amount} دے دیے؟',
  ),
  'Did you receive {amount} from {name}?': (
    '{name} se {amount} mil gaye?',
    '{name} سے {amount} مل گئے؟',
  ),
  'Yes, paid': ('Haan, de diye', 'ہاں، دے دیے'),
  'Yes, received': ('Haan, mil gaye', 'ہاں، مل گئے'),
  'This was due to pay on {date}. Say yes and the khata entry is made and balance updates. If not yet, I will remind tomorrow.':
      (
        'Ye {date} ko dene thay. Haan kahein to khata entry ban jayegi aur balance update ho jayega. Abhi nahi diye to kal phir yaad dila dunga.',
        'یہ {date} کو دینے تھے۔ ہاں کہیں تو کھاتہ اندراج بن جائے گا اور بیلنس اپڈیٹ ہو جائے گا۔ ابھی نہیں دیے تو کل پھر یاد دلا دوں گا۔',
      ),
  'This was due to receive on {date}. Say yes and the khata entry is made and balance updates. If not yet, I will remind tomorrow.':
      (
        'Ye {date} ko lene thay. Haan kahein to khata entry ban jayegi aur balance update ho jayega. Abhi nahi mile to kal phir yaad dila dunga.',
        'یہ {date} کو لینے تھے۔ ہاں کہیں تو کھاتہ اندراج بن جائے گا اور بیلنس اپڈیٹ ہو جائے گا۔ ابھی نہیں ملے تو کل پھر یاد دلا دوں گا۔',
      ),
  'Done, friend! Added ✅{note}': (
    'Ho gaya dost! Add kar diya ✅{note}',
    'ہو گیا دوست! شامل کر دیا ✅{note}',
  ),
  'Done! Budget set ✅': (
    'Ho gaya! Budget set kar diya ✅',
    'ہو گیا! بجٹ مقرر کر دیا ✅',
  ),
  'Done! Budget updated ✅': (
    'Ho gaya! Budget update kar diya ✅',
    'ہو گیا! بجٹ اپڈیٹ کر دیا ✅',
  ),
  'Done, friend! Committee instalment noted ✅': (
    'Ho gaya dost! Committee ki qist note kar li ✅',
    'ہو گیا دوست! کمیٹی کی قسط نوٹ کر لی ✅',
  ),
  'Done, friend! Committee created 🎉': (
    'Ho gaya dost! Committee bana di 🎉',
    'ہو گیا دوست! کمیٹی بنا دی 🎉',
  ),
  'Noted, friend — on {date} you have to pay {name} {amount}, I will remind you. Balance is still: {balance}.':
      (
        'Note kar liya dost, {date} ko {name} ko {amount} dene hain, yaad dila dunga. Abhi balance wahi hai: {balance}.',
        'نوٹ کر لیا دوست، {date} کو {name} کو {amount} دینے ہیں، یاد دلا دوں گا۔ ابھی بیلنس وہی ہے: {balance}۔',
      ),
  'Noted, friend — on {date} you have to receive {amount} from {name}, I will remind you. Balance is still: {balance}.':
      (
        'Note kar liya dost, {date} ko {name} se {amount} lene hain, yaad dila dunga. Abhi balance wahi hai: {balance}.',
        'نوٹ کر لیا دوست، {date} کو {name} سے {amount} لینے ہیں، یاد دلا دوں گا۔ ابھی بیلنس وہی ہے: {balance}۔',
      ),
  'ke liye hai. Message bhejte hi entry add ho jati hai — card par Undo/Edit hai.':
      (
        'ke liye hai. Message bhejte hi entry add ho jati hai — card par Undo/Edit hai.',
        'کے لیے ہے۔ پیغام بھیجتے ہی اندراج شامل ہو جاتا ہے — کارڈ پر واپس کریں/ترمیم ہے۔',
      ),
  '{amount} to pay': ('{amount} dene hain', '{amount} دینے ہیں'),
  '{amount} to receive': ('{amount} lene hain', '{amount} لینے ہیں'),
  'Settled': ('Hisaab barabar', 'حساب برابر'),
  'Save this entry?': ('Entry save karein?', 'اندراج محفوظ کریں؟'),
  'You have typed something that has not been saved yet. Save it, keep editing, or delete it?':
      (
        'Aap ne kuch likha hai jo abhi save nahi hua. Entry save kar dun, edit jaari rakhein, ya delete kar dun?',
        'آپ نے کچھ لکھا ہے جو ابھی محفوظ نہیں ہوا۔ اندراج محفوظ کر دوں، ترمیم جاری رکھیں، یا حذف کر دوں؟',
      ),
  'Delete it': ('Delete kar dein', 'حذف کر دیں'),
  'Add udhar entry': ('Udhar entry add karein', 'ادھار اندراج شامل کریں'),
  'Add committee': ('Committee add karein', 'کمیٹی شامل کریں'),
  'Open zakat calculator': (
    'Zakat calculator kholein',
    'زکوٰۃ کیلکولیٹر کھولیں',
  ),
  'Add budget': ('Budget add karein', 'بجٹ شامل کریں'),
  'Add savings goal': ('Bachat ka hadaf add karein', 'بچت کا ہدف شامل کریں'),
  'Add bill': ('Bill add karein', 'بل شامل کریں'),
  'Insights': ('Jaiza', 'جائزہ'),
  'Goal complete ho gaya': ('Goal complete ho gaya', 'ہدف مکمل ہو گیا'),
  '1. On Home, add income and expenses with the + button.\n2. Tap the AI pill on Home to add by voice or typing ("Ahmed se 5000 udhar liye") or to ask where your money went.\n3. Set budgets, goals and bills in Plan, and Udhar Khata, from the menu (☰).\n4. Export a backup or delete your account from Profile → Data and privacy.\n\nRefunds reduce spending, and pending transactions are excluded until posted.\n\nSupport contact details will be added before public release.':
      (
        '1. Home par + button se income aur kharche add karein.\n2. Home par AI pill daba kar bol kar ya likh kar add karein ("Ahmed se 5000 udhar liye") ya poochhein paise kahan gaye.\n3. Budget, goal aur bill Plan mein, aur Udhar Khata, menu (☰) se set karein.\n4. Profile → Data aur privacy se backup export karein ya account delete karein.\n\nRefund se kharcha kam hota hai, aur pending transactions posted hone tak shamil nahi hote.\n\nSupport ki tafseel public release se pehle add ho jayegi.',
        '۱۔ ہوم پر + بٹن سے آمدنی اور اخراجات شامل کریں۔\n۲۔ ہوم پر AI گولی دبا کر بول کر یا لکھ کر شامل کریں ("Ahmed se 5000 udhar liye") یا پوچھیں پیسے کہاں گئے۔\n۳۔ بجٹ، اہداف اور بل منصوبے میں، اور ادھار کھاتہ، مینو (☰) سے مقرر کریں۔\n۴۔ پروفائل → ڈیٹا اور رازداری سے بیک اپ برآمد کریں یا اکاؤنٹ حذف کریں۔\n\nرقم کی واپسی سے خرچ کم ہوتا ہے، اور زیر التوا لین دین درج ہونے تک شامل نہیں ہوتے۔\n\nمعاونت کی تفصیل عوامی اجراء سے پہلے شامل ہو جائے گی۔',
      ),
  'Accounts, transactions, budgets, goals, bills, Udhar Khata and preferences':
      (
        'Account, transactions, budget, goal, bill, Udhar Khata aur tarjeehat',
        'اکاؤنٹ، لین دین، بجٹ، اہداف، بل، ادھار کھاتہ اور ترجیحات',
      ),
  'Add a goal with a target amount and date to see the monthly pace needed.': (
    'Target raqam aur date ke saath goal add karein taake mahina pace nazar aaye.',
    'ہدف رقم اور تاریخ کے ساتھ گول شامل کریں تاکہ ماہانہ رفتار نظر آئے۔',
  ),
  'Add income or an expense and this report will be calculated from your entries.':
      (
        'Income ya kharcha add karein, ye report aapki entries se ban jayegi.',
        'آمدنی یا خرچ شامل کریں، یہ رپورٹ آپ کے اندراجات سے بن جائے گی۔',
      ),
  'Add recurring bills or expected income so Home and the cash-flow estimate can plan around them.':
      (
        'Har dafa ke bills ya expected income add karein taake Home aur cash-flow andaza in ke gird plan kar sake.',
        'باقاعدہ بل یا متوقع آمدنی شامل کریں تاکہ ہوم اور کیش فلو اندازہ ان کے گرد منصوبہ بنا سکے۔',
      ),
  'Bol kar ya likh kar entry add karein, ya apne records ke baare mein poochhein.':
      (
        'Bol kar ya likh kar entry add karein, ya apne records ke baare mein poochhein.',
        'بول کر یا لکھ کر اندراج شامل کریں، یا اپنے ریکارڈ کے بارے میں پوچھیں۔',
      ),
  'Cash hisaab aur lene/dene khata se prefill hain — badal sakte hain. Aaj ka sona/chandi rate app khud le aata hai (international rate PKR mein, source + date neeche); Pakistan sarafa rate thora zyada ho sakta hai, wo ho to khud likh dein. AI chat mein "zakat kitni banti hai" likhne se AI khud rate le kar hisaab kar dega.':
      (
        'Cash hisaab aur lene/dene khata se prefill hain — badal sakte hain. Aaj ka sona/chandi rate app khud le aata hai (international rate PKR mein, source + date neeche); Pakistan sarafa rate thora zyada ho sakta hai, wo ho to khud likh dein. AI chat mein "zakat kitni banti hai" likhne se AI khud rate le kar hisaab kar dega.',
        'نقد حساب اور لینے/دینے کھاتہ سے پہلے سے بھرا ہے — بدل سکتے ہیں۔ آج کا سونا/چاندی ریٹ ایپ خود لے آتی ہے (بین الاقوامی ریٹ PKR میں، ماخذ + تاریخ نیچے)؛ پاکستان صرافہ ریٹ تھوڑا زیادہ ہو سکتا ہے، وہ ہو تو خود لکھ دیں۔ AI چیٹ میں "zakat kitni banti hai" لکھنے سے AI خود ریٹ لے کر حساب کر دے گا۔',
      ),
  'Choose a new password for your account. If this link has expired, request a fresh reset email and use the newest link.':
      (
        'Apne account ke liye naya password chunein. Agar ye link expire ho gaya hai to nayi reset email mangwayein aur sab se naya link use karein.',
        'اپنے اکاؤنٹ کے لیے نیا پاس ورڈ چنیں۔ اگر یہ لنک ختم ہو گیا ہے تو نئی ری سیٹ ای میل منگوائیں اور سب سے نیا لنک استعمال کریں۔',
      ),
  'Committee ki qistein, pot aur apni bari yahan track karein. AI chat mein "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai" likhne se bhi ban jati hai.':
      (
        'Committee ki qistein, pot aur apni bari yahan track karein. AI chat mein "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai" likhne se bhi ban jati hai.',
        'کمیٹی کی قسطیں، پوٹ اور اپنی باری یہاں دیکھیں۔ AI چیٹ میں "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai" لکھنے سے بھی بن جاتی ہے۔',
      ),
  'Core money tracking stays free and your data is always accessible, whatever plan you are on. Premium prices will be announced before billing launches — nothing is charged in this build.':
      (
        'Bunyadi paisa tracking muft rahegi aur aapka data hamesha aapke paas rahega, jo bhi plan ho. Premium qeematein billing shuru hone se pehle batayi jayengi — is build mein kuch charge nahi hota.',
        'بنیادی پیسہ ٹریکنگ مفت رہے گی اور آپ کا ڈیٹا ہمیشہ آپ کے پاس رہے گا، جو بھی منصوبہ ہو۔ پریمیم قیمتیں بلنگ شروع ہونے سے پہلے بتائی جائیں گی — اس بلڈ میں کچھ وصول نہیں ہوتا۔',
      ),
  'Create an account with email and password. You must be 18 or older. We will send a verification link before your first sign-in. Guest mode remains fully available.':
      (
        'Email aur password se account banayein. Umar 18 ya zyada honi chahiye. Pehle sign-in se pehle verification link bhejenge. Guest mode bhi poori tarah available hai.',
        'ای میل اور پاس ورڈ سے اکاؤنٹ بنائیں۔ عمر 18 یا زیادہ ہونی چاہیے۔ پہلے سائن ان سے پہلے تصدیقی لنک بھیجیں گے۔ مہمان موڈ بھی پوری طرح دستیاب ہے۔',
      ),
  'Device copy cleared — cloud data downloaded again': (
    'Device copy saaf ho gayi — cloud data dobara download ho gaya',
    'ڈیوائس کاپی صاف ہو گئی — کلاؤڈ ڈیٹا دوبارہ ڈاؤن لوڈ ہو گیا',
  ),
  'Enter your account email and we will send a link to set a new password.': (
    'Apne account ki email likhein, naya password set karne ka link bhejenge.',
    'اپنے اکاؤنٹ کی ای میل لکھیں، نیا پاس ورڈ مقرر کرنے کا لنک بھیجیں گے۔',
  ),
  'Estimate only, based on confirmed bills, expected income, and goal pace you recorded. It is not a guaranteed balance.':
      (
        'Sirf andaza hai, pakke bills, expected income aur goal pace par jo aap ne likha. Ye pakka balance nahi hai.',
        'صرف اندازہ ہے، پکے بلوں، متوقع آمدنی اور ہدف رفتار پر جو آپ نے لکھا۔ یہ پکا بیلنس نہیں ہے۔',
      ),
  'File sharing failed, so the export was copied to your clipboard instead.': (
    'File share nahi ho saki, is liye export clipboard par copy kar diya gaya.',
    'فائل شیئر نہیں ہو سکی، اس لیے برآمد کلپ بورڈ پر نقل کر دی گئی۔',
  ),
  'First enter your current password. The new password fields appear only after it matches.':
      (
        'Pehle maujooda password likhein. Naye password wale khane tabhi aayenge jab ye mil jaye.',
        'پہلے موجودہ پاس ورڈ لکھیں۔ نئے پاس ورڈ والے خانے تبھی آئیں گے جب یہ مل جائے۔',
      ),
  'Full JSON backup or transactions CSV, shared as a file': (
    'Mukammal JSON backup ya transactions CSV, file ke tor par share hota hai',
    'مکمل JSON بیک اپ یا لین دین CSV، فائل کے طور پر شیئر ہوتا ہے',
  ),
  'Google does not share your date of birth with us. This app is for adults, so please confirm you are 18 or older. This is asked once and never shown publicly.':
      (
        'Google aapki tareekh-e-paidaish humein nahi deta. Ye app balighon ke liye hai, is liye confirm karein ke umar 18 ya zyada hai. Ye sirf aik dafa poochha jata hai aur kabhi sab ko nahi dikhaya jata.',
        'Google آپ کی تاریخ پیدائش ہمیں نہیں دیتا۔ یہ ایپ بالغوں کے لیے ہے، اس لیے تصدیق کریں کہ عمر 18 یا زیادہ ہے۔ یہ صرف ایک دفعہ پوچھا جاتا ہے اور کبھی سب کو نہیں دکھایا جاتا۔',
      ),
  'Kisi se paise liye ya kisi ko diye — yahan hisaab rakhein. AI chat mein "Ahmed se 5000 udhar liye" likhne se bhi entry ban jati hai.':
      (
        'Kisi se paise liye ya kisi ko diye — yahan hisaab rakhein. AI chat mein "Ahmed se 5000 udhar liye" likhne se bhi entry ban jati hai.',
        'کسی سے پیسے لیے یا کسی کو دیے — یہاں حساب رکھیں۔ AI چیٹ میں "Ahmed se 5000 udhar liye" لکھنے سے بھی اندراج بن جاتا ہے۔',
      ),
  'Log in with your email account. Guest mode also works fully, with data kept on this device.':
      (
        'Apne email account se log in karein. Guest mode bhi poora chalta hai, data isi device par rehta hai.',
        'اپنے ای میل اکاؤنٹ سے لاگ ان کریں۔ مہمان موڈ بھی پورا چلتا ہے، ڈیٹا اسی ڈیوائس پر رہتا ہے۔',
      ),
  'Nisab (sona 87.48g / chandi 612.36g) par 2.5%. Cash aur khata se prefill ho jayega; aaj ka sona/chandi rate app khud le aata hai.':
      (
        'Nisab (sona 87.48g / chandi 612.36g) par 2.5%. Cash aur khata se prefill ho jayega; aaj ka sona/chandi rate app khud le aata hai.',
        'نصاب (سونا 87.48g / چاندی 612.36g) پر 2.5%۔ نقد اور کھاتہ سے پہلے سے بھر جائے گا؛ آج کا سونا/چاندی ریٹ ایپ خود لے آتی ہے۔',
      ),
  'No email yet? Check spam or promotions. Links expire, so use the newest one.':
      (
        'Email abhi nahi aayi? Spam ya promotions dekhein. Link expire ho jate hain, sab se naya wala use karein.',
        'ای میل ابھی نہیں آئی؟ سپام یا پروموشنز دیکھیں۔ لنک ختم ہو جاتے ہیں، سب سے نیا والا استعمال کریں۔',
      ),
  'Only your recorded data is used. Pending transactions do not count. Adjust the buffer in Profile settings.':
      (
        'Sirf aapka likha hua data use hota hai. Pending transactions shamil nahi hote. Buffer Profile settings se badlein.',
        'صرف آپ کا لکھا ہوا ڈیٹا استعمال ہوتا ہے۔ زیر التوا لین دین شامل نہیں ہوتے۔ بفر پروفائل ترتیبات سے بدلیں۔',
      ),
  'Permanently deletes your account and all synced data from the server': (
    'Aapka account aur saara synced data server se hamesha ke liye delete kar deta hai',
    'آپ کا اکاؤنٹ اور سارا ہم آہنگ ڈیٹا سرور سے ہمیشہ کے لیے حذف کر دیتا ہے',
  ),
  'Person name and an amount greater than zero are needed.': (
    'Banday ka naam aur zero se zyada raqam chahiye.',
    'بندے کا نام اور صفر سے زیادہ رقم چاہیے۔',
  ),
  'Menu (☰) → Plan mein ja kar goal/budget/bill edit kar lein, dost!': (
    'Menu (☰) → Plan mein ja kar goal/budget/bill edit kar lein, dost!',
    'مینو (☰) → منصوبہ میں جا کر ہدف/بجٹ/بل ترمیم کر لیں، دوست!',
  ),
  'Reminders is phone par aayenge — bill due hone se pehle aur udhar wapas karne ki date par. Pehli dafa phone permission mangega; mana kar dein to kuch nahi aayega, app phir bhi chalegi.':
      (
        'Reminders is phone par aayenge — bill due hone se pehle aur udhar wapas karne ki date par. Pehli dafa phone permission mangega; mana kar dein to kuch nahi aayega, app phir bhi chalegi.',
        'یاد دہانیاں اس فون پر آئیں گی — بل واجب ہونے سے پہلے اور ادھار واپس کرنے کی تاریخ پر۔ پہلی دفعہ فون اجازت مانگے گا؛ منع کر دیں تو کچھ نہیں آئے گا، ایپ پھر بھی چلے گی۔',
      ),
  'Saari khata entries aur unki linked transactions delete ho jayengi. Undo se wapas aa sakti hain.':
      (
        'Saari khata entries aur unki linked transactions delete ho jayengi. Undo se wapas aa sakti hain.',
        'سارے کھاتہ اندراجات اور ان سے جڑا لین دین حذف ہو جائے گا۔ واپس کریں سے واپس آ سکتے ہیں۔',
      ),
  'Set an overall or category budget and progress is calculated from your recorded spending.':
      (
        'Kul ya category budget set karein, progress aapke likhe kharche se banti hai.',
        'کل یا کیٹیگری بجٹ مقرر کریں، پیش رفت آپ کے لکھے خرچ سے بنتی ہے۔',
      ),
  'The trend is reconstructed from your recorded transactions.': (
    'Ye trend aapke likhe transactions se banta hai.',
    'یہ رجحان آپ کے لکھے لین دین سے بنتا ہے۔',
  ),
  'This app is for adults aged 18 or older, so we have signed you out. Your account has not been deleted; contact support if you believe this is a mistake.':
      (
        'Ye app 18 ya zyada umar walon ke liye hai, is liye aapko sign out kar diya gaya. Account delete nahi hua; agar ye ghalti lagti hai to support se rabta karein.',
        'یہ ایپ 18 یا زیادہ عمر والوں کے لیے ہے، اس لیے آپ کو سائن آؤٹ کر دیا گیا۔ اکاؤنٹ حذف نہیں ہوا؛ اگر یہ غلطی لگتی ہے تو معاونت سے رابطہ کریں۔',
      ),
  'This estimate goes below zero. The confirmed bills above are what drive it — consider adjusting timing or amounts.':
      (
        'Ye andaza zero se neeche jata hai. Upar wale pakke bills is ki wajah hain — waqt ya raqam badalne par ghaur karein.',
        'یہ اندازہ صفر سے نیچے جاتا ہے۔ اوپر والے پکے بل اس کی وجہ ہیں — وقت یا رقم بدلنے پر غور کریں۔',
      ),
  'This sign-in method arrives in a later phase. Google and email already link to one account without duplicate profiles.':
      (
        'Ye sign-in tareeqa baad wale phase mein aayega. Google aur email pehle hi aik account se jud jate hain, duplicate profile nahi banti.',
        'یہ سائن ان طریقہ بعد والے مرحلے میں آئے گا۔ Google اور ای میل پہلے ہی ایک اکاؤنٹ سے جڑ جاتے ہیں، نقل پروفائل نہیں بنتی۔',
      ),
  'Trash khaali hai. Delete ki hui cheezein 30 din tak yahan rehti hain, phir khud saaf ho jati hain.':
      (
        'Trash khaali hai. Delete ki hui cheezein 30 din tak yahan rehti hain, phir khud saaf ho jati hain.',
        'کوڑا دان خالی ہے۔ حذف شدہ چیزیں 30 دن تک یہاں رہتی ہیں، پھر خود صاف ہو جاتی ہیں۔',
      ),
  'Understand where your money goes, plan bills and goals, and ask questions answered from your own records.':
      (
        'Samjhein paise kahan jate hain, bill aur goal plan karein, aur apne records se jawab paayein.',
        'سمجھیں پیسے کہاں جاتے ہیں، بل اور اہداف کا منصوبہ بنائیں، اور اپنے ریکارڈ سے جواب پائیں۔',
      ),
  'Used only to confirm you are 18 or older. Never shown publicly.': (
    'Sirf ye confirm karne ke liye ke umar 18 ya zyada hai. Kabhi sab ko nahi dikhaya jata.',
    'صرف یہ تصدیق کرنے کے لیے کہ عمر 18 یا زیادہ ہے۔ کبھی سب کو نہیں دکھایا جاتا۔',
  ),
  'When billing launches: exact price, billing period, renewal terms, and any trial will be shown before purchase. Cancellation stays in your App Store / Google Play subscription settings, and Premium features — never your data — are what change if a subscription ends.':
      (
        'Jab billing shuru hogi: asal qeemat, billing muddat, renewal shartein aur koi trial khareed se pehle dikhaya jayega. Cancel karna App Store / Google Play subscription settings mein rahega, aur subscription khatam ho to Premium features badlenge — aapka data kabhi nahi.',
        'جب بلنگ شروع ہوگی: اصل قیمت، بلنگ مدت، تجدید شرائط اور کوئی آزمائش خرید سے پہلے دکھائی جائے گی۔ منسوخی App Store / Google Play سبسکرپشن ترتیبات میں رہے گی، اور سبسکرپشن ختم ہو تو پریمیم خصوصیات بدلیں گی — آپ کا ڈیٹا کبھی نہیں۔',
      ),
  'You are in guest mode. Guest data can be deleted from Profile → Delete all my data.':
      (
        'Aap guest mode mein hain. Guest data Profile → Mera saara data delete karein se delete ho sakta hai.',
        'آپ مہمان موڈ میں ہیں۔ مہمان ڈیٹا پروفائل → میرا سارا ڈیٹا حذف کریں سے حذف ہو سکتا ہے۔',
      ),
  'Your records only — no passwords or keys. The file contains your financial data, so share it carefully.':
      (
        'Sirf aapke records — password ya key nahi. File mein aapka maali data hai, ehtiyaat se share karein.',
        'صرف آپ کے ریکارڈ — پاس ورڈ یا کلید نہیں۔ فائل میں آپ کا مالی ڈیٹا ہے، احتیاط سے شیئر کریں۔',
      ),
  'Log in and continue tracking your daily expenses': (
    'Log in karein aur apne roz ke kharche track karte rahein',
    'لاگ ان کریں اور اپنے روز کے اخراجات کا حساب رکھتے رہیں',
  ),
  'Sign up and start tracking your daily expenses': (
    'Sign up karein aur apne roz ke kharche track karna shuru karein',
    'سائن اپ کریں اور اپنے روز کے اخراجات کا حساب رکھنا شروع کریں',
  ),
  'Guest mode keeps everything on this device. Create an account and your records sync securely to the cloud.':
      (
        'Guest mode mein sab kuch isi device par rehta hai. Account banayein to records mehfooz tareeqe se cloud par sync ho jate hain.',
        'مہمان موڈ میں سب کچھ اسی ڈیوائس پر رہتا ہے۔ اکاؤنٹ بنائیں تو ریکارڈ محفوظ طریقے سے کلاؤڈ پر ہم آہنگ ہو جاتا ہے۔',
      ),
  'Guest mode keeps everything on this device. Account sync is not connected in this build.':
      (
        'Guest mode mein sab kuch isi device par rehta hai. Is build mein account sync connected nahi hai.',
        'مہمان موڈ میں سب کچھ اسی ڈیوائس پر رہتا ہے۔ اس بلڈ میں اکاؤنٹ ہم آہنگی منسلک نہیں ہے۔',
      ),
  'Hide password': ('Password chhupayein', 'پاس ورڈ چھپائیں'),
  'Show password': ('Password dikhayein', 'پاس ورڈ دکھائیں'),
  'Enter your password': ('Apna password likhein', 'اپنا پاس ورڈ لکھیں'),
  'Use at least 8 characters': (
    'Kam az kam 8 characters use karein',
    'کم از کم 8 حروف استعمال کریں',
  ),
  'Enter your current password': (
    'Maujooda password likhein',
    'موجودہ پاس ورڈ لکھیں',
  ),
  'New password must be different': (
    'Naya password purane se alag hona chahiye',
    'نیا پاس ورڈ پرانے سے الگ ہونا چاہیے',
  ),
  'Passwords do not match': (
    'Password match nahi karte',
    'پاس ورڈ میل نہیں کھاتے',
  ),
  'Enter a valid email address': (
    'Sahi email address likhein',
    'درست ای میل ایڈریس لکھیں',
  ),
  'Your email is verified. You are signed in as {email}.': (
    'Aapki email verified hai. Aap {email} ke tor par sign in hain.',
    'آپ کی ای میل تصدیق شدہ ہے۔ آپ {email} کے طور پر سائن ان ہیں۔',
  ),
  'We sent a verification link to {email}. Open it on this device to finish creating your account, then log in.':
      (
        'Hum ne {email} par verification link bheja hai. Account mukammal karne ke liye isi device par kholein, phir log in karein.',
        'ہم نے {email} پر تصدیقی لنک بھیجا ہے۔ اکاؤنٹ مکمل کرنے کے لیے اسی ڈیوائس پر کھولیں، پھر لاگ ان کریں۔',
      ),
  'Resend link in {seconds}s': (
    'Link {seconds}s mein dobara bhejein',
    'لنک {seconds}s میں دوبارہ بھیجیں',
  ),
  'Resend verification link': (
    'Verification link dobara bhejein',
    'تصدیقی لنک دوبارہ بھیجیں',
  ),
  'Enter your new email address.': (
    'Apna naya email address likhein.',
    'اپنا نیا ای میل ایڈریس لکھیں۔',
  ),
  'Your current email is {email}. We will send a confirmation link to the new address; nothing changes until you confirm.':
      (
        'Aapki maujooda email {email} hai. Naye address par confirmation link bhejenge; confirm karne tak kuch nahi badlega.',
        'آپ کی موجودہ ای میل {email} ہے۔ نئے ایڈریس پر تصدیقی لنک بھیجیں گے؛ تصدیق کرنے تک کچھ نہیں بدلے گا۔',
      ),
  'Verify current password': (
    'Maujooda password verify karein',
    'موجودہ پاس ورڈ تصدیق کریں',
  ),
  'Today': ('Aaj', 'آج'),
  'Yesterday': ('Kal', 'کل'),
  '{name} due {date}': ('{name} {date} ko due hai', '{name} {date} کو واجب ہے'),
  '1 confirmed bill due in the next 30 days': (
    'Aglay 30 din mein 1 pakka bill due hai',
    'اگلے 30 دن میں 1 پکا بل واجب ہے',
  ),
  '{count} confirmed bills due in the next 30 days': (
    'Aglay 30 din mein {count} pakke bill due hain',
    'اگلے 30 دن میں {count} پکے بل واجب ہیں',
  ),
  'your savings goal pace': ('aapki bachat goal pace', 'آپ کی بچت ہدف رفتار'),
  'your safety buffer': ('aapka safety buffer', 'آپ کا حفاظتی بفر'),
  'No confirmed bills due in the next 30 days, so this matches your balance.': (
    'Aglay 30 din mein koi pakka bill due nahi, is liye ye balance ke barabar hai.',
    'اگلے 30 دن میں کوئی پکا بل واجب نہیں، اس لیے یہ بیلنس کے برابر ہے۔',
  ),
  '{items} and {last}': ('{items} aur {last}', '{items} اور {last}'),
  'After {list}.': ('{list} ke baad.', '{list} کے بعد۔'),
  'Nothing matches': ('Kuch match nahi hua', 'کچھ میل نہیں کھایا'),
  'Add your first income or expense and it will appear here.': (
    'Pehli income ya kharcha add karein, yahan nazar aayega.',
    'پہلی آمدنی یا خرچ شامل کریں، یہاں نظر آئے گا۔',
  ),
  'Try a different search or filter.': (
    'Doosri search ya filter try karein.',
    'دوسری تلاش یا فلٹر آزمائیں۔',
  ),
  'Clear search & filter': (
    'Search aur filter saaf karein',
    'تلاش اور فلٹر صاف کریں',
  ),
  'Spending is higher than the same point last month.': (
    'Kharcha pichhle mahine ke isi point se zyada hai.',
    'خرچ پچھلے مہینے کے اسی نقطے سے زیادہ ہے۔',
  ),
  'Spending is lower than the same point last month.': (
    'Kharcha pichhle mahine ke isi point se kam hai.',
    'خرچ پچھلے مہینے کے اسی نقطے سے کم ہے۔',
  ),
  'Spending matches the same point last month.': (
    'Kharcha pichhle mahine ke isi point ke barabar hai.',
    'خرچ پچھلے مہینے کے اسی نقطے کے برابر ہے۔',
  ),
  '{spent} of {limit}': ('{limit} mein se {spent}', '{limit} میں سے {spent}'),
  '{type} added': ('{type} add ho gaya', '{type} شامل ہو گیا'),
  'Enter an amount greater than zero': (
    'Zero se zyada raqam likhein',
    'صفر سے زیادہ رقم لکھیں',
  ),
  'Source (e.g. Salary)': ('Zariya (maslan Tankhwa)', 'ذریعہ (مثلاً تنخواہ)'),
  'Give this transaction a name': (
    'Is transaction ko naam dein',
    'اس لین دین کو نام دیں',
  ),
  'Add {type}': ('{type} add karein', '{type} شامل کریں'),
  'Balances and reports will be recalculated without it. You can undo right after deleting.':
      (
        'Is ke baghair balance aur reports dobara baneinge. Delete karte hi wapas bhi kar sakte hain.',
        'اس کے بغیر بیلنس اور رپورٹس دوبارہ بنیں گی۔ حذف کرتے ہی واپس بھی کر سکتے ہیں۔',
      ),
  'Name cannot be empty': (
    'Naam khaali nahi ho sakta',
    'نام خالی نہیں ہو سکتا',
  ),
  '{action} not connected yet': (
    '{action} abhi connected nahi hai',
    '{action} ابھی منسلک نہیں ہے',
  ),
  '{action} is not connected yet. Premium billing arrives with the RevenueCat phase. Until then every core feature stays available and your data is never locked behind a plan.':
      (
        '{action} abhi connected nahi hai. Premium billing RevenueCat phase ke saath aayegi. Tab tak har bunyadi feature available hai aur aapka data kabhi plan ke peeche band nahi hoga.',
        '{action} ابھی منسلک نہیں ہے۔ پریمیم بلنگ RevenueCat مرحلے کے ساتھ آئے گی۔ تب تک ہر بنیادی خصوصیت دستیاب ہے اور آپ کا ڈیٹا کبھی منصوبے کے پیچھے بند نہیں ہوگا۔',
      ),
  'Premium purchase': ('Premium khareed', 'پریمیم خرید'),
  'Free': ('Muft', 'مفت'),
  'forever': ('hamesha ke liye', 'ہمیشہ کے لیے'),
  'Premium Monthly': ('Premium Mahina', 'پریمیم ماہانہ'),
  'Premium Annual': ('Premium Saalana', 'پریمیم سالانہ'),
  'Price to be announced': (
    'Qeemat jald batayi jayegi',
    'قیمت جلد بتائی جائے گی',
  ),
  'per month': ('har mahine', 'ہر مہینے'),
  'per year': ('har saal', 'ہر سال'),
  'Money overview and available-to-spend': (
    'Paison ka jaiza aur kharch ke liye available raqam',
    'پیسوں کا جائزہ اور خرچ کے لیے دستیاب رقم',
  ),
  'Manual income and expense tracking': (
    'Haath se income aur kharcha likhna',
    'ہاتھ سے آمدنی اور خرچ لکھنا',
  ),
  'Basic categories and reports': (
    'Bunyadi categories aur reports',
    'بنیادی کیٹیگریز اور رپورٹس',
  ),
  'Budgets, goals, and bills': ('Budget, goal aur bill', 'بجٹ، اہداف اور بل'),
  'AI answers from your recorded data': (
    'Aapke likhe data se AI jawab',
    'آپ کے لکھے ڈیٹا سے AI جواب',
  ),
  'Everything in Free': ('Muft wala sab kuch', 'مفت والا سب کچھ'),
  'Expanded budgets and savings goals': (
    'Zyada budget aur bachat goal',
    'زیادہ بجٹ اور بچت اہداف',
  ),
  'Advanced reports and insights': (
    'Behtar reports aur jaiza',
    'بہتر رپورٹس اور جائزہ',
  ),
  'Recurring-payment and subscription tracking': (
    'Har dafa ki payment aur subscription tracking',
    'باقاعدہ ادائیگی اور سبسکرپشن ٹریکنگ',
  ),
  'Configurable alerts': ('Apni marzi ke alerts', 'اپنی مرضی کے الرٹس'),
  'Enhanced AI assistance': ('Behtar AI madad', 'بہتر AI مدد'),
  'Everything in Premium Monthly': (
    'Premium Mahina wala sab kuch',
    'پریمیم ماہانہ والا سب کچھ',
  ),
  'Annual billing (savings disclosed before purchase)': (
    'Saalana billing (bachat khareed se pehle batayi jayegi)',
    'سالانہ بلنگ (بچت خرید سے پہلے بتائی جائے گی)',
  ),
  'Income versus spending chart with {count} periods': (
    '{count} muddaton ka income banaam kharcha chart',
    '{count} مدتوں کا آمدنی بمقابلہ خرچ چارٹ',
  ),
  '{label} — AI assistant chat': (
    '{label} — AI assistant chat',
    '{label} — AI معاون چیٹ',
  ),
  'Overdue — was due to pay on {date}': (
    'Overdue — {date} ko dene thay',
    'واجب الادا گزر گیا — {date} کو دینے تھے',
  ),
  'Overdue — was due to receive on {date}': (
    'Overdue — {date} ko lene thay',
    'واجب الادا گزر گیا — {date} کو لینے تھے',
  ),
  'To pay today': ('Aaj dene hain', 'آج دینے ہیں'),
  'To receive today': ('Aaj lene hain', 'آج لینے ہیں'),
  'To pay tomorrow': ('Kal dene hain', 'کل دینے ہیں'),
  'To receive tomorrow': ('Kal lene hain', 'کل لینے ہیں'),
  'To pay on {date}': ('{date} ko dene hain', '{date} کو دینے ہیں'),
  'To receive on {date}': ('{date} ko lene hain', '{date} کو لینے ہیں'),
  'Upcoming: {items}': ('Aanay walay: {items}', 'آنے والے: {items}'),
  'Pay {name} {amount} on {date}': (
    '{date} ko {name} ko {amount} dene hain',
    '{date} کو {name} کو {amount} دینے ہیں',
  ),
  'Receive {amount} from {name} on {date}': (
    '{date} ko {name} se {amount} lene hain',
    '{date} کو {name} سے {amount} لینے ہیں',
  ),
  'Last: {date} · {time}': ('Aakhri: {date} · {time}', 'آخری: {date} · {time}'),
  '{name} deleted from Udhar Khata': (
    '{name} Udhar Khata se delete ho gaya',
    '{name} ادھار کھاتہ سے حذف ہو گیا',
  ),
  'Settled up': ('Hisaab barabar hai', 'حساب برابر ہے'),
  'You have to pay {name}': ('{name} ko dene hain', '{name} کو دینے ہیں'),
  'You have to receive from {name}': (
    '{name} se lene hain',
    '{name} سے لینے ہیں',
  ),
  'Pay {amount} on {date}': (
    '{date} ko {amount} dene hain',
    '{date} کو {amount} دینے ہیں',
  ),
  'Receive {amount} on {date}': (
    '{date} ko {amount} lene hain',
    '{date} کو {amount} لینے ہیں',
  ),
  'Overdue — not in the balance yet': (
    'Overdue — abhi balance mein shamil nahi',
    'واجب الادا گزر گیا — ابھی بیلنس میں شامل نہیں',
  ),
  'Not in the balance yet, reminder is set': (
    'Abhi balance mein shamil nahi, reminder set hai',
    'ابھی بیلنس میں شامل نہیں، یاد دہانی مقرر ہے',
  ),
  'Mark received': ('Mark received (mil gaye)', 'وصول شدہ نشان زد کریں'),
  ' · Due {date}': (' · Due {date}', ' · واجب {date}'),
  'Add ledger entry': ('Khata entry add karein', 'کھاتہ اندراج شامل کریں'),
  'Edit entry': ('Entry edit karein', 'اندراج ترمیم کریں'),
  'Set a date for the reminder': (
    'Reminder ke liye date set karein',
    'یاد دہانی کے لیے تاریخ مقرر کریں',
  ),
  '{members} members · {instalment}/month · pot {pot}\n{paid}/{members} instalments paid · {next} · {turn}':
      (
        '{members} banday · {instalment}/mahina · pot {pot}\n{paid}/{members} qistein di · {next} · {turn}',
        '{members} بندے · {instalment}/مہینہ · پوٹ {pot}\n{paid}/{members} قسطیں دیں · {next} · {turn}',
      ),
  'all instalments complete': ('saari qistein mukammal', 'ساری قسطیں مکمل'),
  'next instalment {date} (overdue)': (
    'agli qist {date} (overdue)',
    'اگلی قسط {date} (واجب الادا گزر گئی)',
  ),
  'next instalment {date}': ('agli qist {date}', 'اگلی قسط {date}'),
  'pot received': ('pot mil chuka', 'پوٹ مل چکا'),
  'turn month {month} has passed': (
    'bari month {month} guzar gaya',
    'باری مہینہ {month} گزر گیا',
  ),
  'turn in month {month}, {days} days left': (
    'bari month {month} mein, {days} din baqi',
    'باری مہینہ {month} میں، {days} دن باقی',
  ),
  '{name} deleted': ('{name} delete ho gaya', '{name} حذف ہو گیا'),
  '{members} members · {months} months': (
    '{members} banday · {months} mahine',
    '{members} بندے · {months} مہینے',
  ),
  'Month {month} · {date}': (
    'Month {month} · {date}',
    'مہینہ {month} · {date}',
  ),
  'Pot of {amount} received, noted 🎉': (
    'Pot {amount} mil gaya note kar liya 🎉',
    'پوٹ {amount} مل گیا نوٹ کر لیا 🎉',
  ),
  'Pot received ({amount})': (
    'Pot mil gaya ({amount})',
    'پوٹ مل گیا ({amount})',
  ),
  'Month {month} · my turn 🎉': (
    'Month {month} · meri bari 🎉',
    'مہینہ {month} · میری باری 🎉',
  ),
  'Month {month}': ('Month {month}', 'مہینہ {month}'),
  'Instalment paid {date}': ('Qist di {date}', 'قسط دی {date}'),
  'Due {date} · overdue': (
    '{date} ko deni hai · overdue',
    '{date} کو دینی ہے · واجب الادا گزر گئی',
  ),
  'silver': ('chandi', 'چاندی'),
  'gold': ('sona', 'سونا'),
  'Below nisab — no zakat': (
    'Nisab se kam — zakat nahi',
    'نصاب سے کم — زکوٰۃ نہیں',
  ),
  'Fetched today\'s rate ✨ {date} · {source}. Gold 24K {gold}/tola, silver {silver}/tola. If the sarafa rate differs, change it yourself.':
      (
        'Aaj ka rate le aaya ✨ {date} · {source}. Sona 24K {gold}/tola, chandi {silver}/tola. Sarafa rate mukhtalif ho to khud badal dein.',
        'آج کا ریٹ لے آیا ✨ {date} · {source}۔ سونا 24K {gold}/تولہ، چاندی {silver}/تولہ۔ صرافہ ریٹ مختلف ہو تو خود بدل دیں۔',
      ),
  'Could not fetch the rate (check your internet). The app never invents a rate — enter the sarafa rate yourself.':
      (
        'Rate fetch nahi ho saka (internet check karein). App rate invent nahi karta — sarafa rate khud likh dein.',
        'ریٹ نہیں مل سکا (انٹرنیٹ دیکھیں)۔ ایپ ریٹ نہیں بناتی — صرافہ ریٹ خود لکھ دیں۔',
      ),
  'Fetching rate…': ('Rate le raha hun…', 'ریٹ لے رہا ہوں…'),
  'Fetch today\'s rate': ('Aaj ka rate le aao', 'آج کا ریٹ لے آؤ'),
  'Cash (at home) {currency}': (
    'Cash (ghar par) {currency}',
    'نقد (گھر پر) {currency}',
  ),
  'Money in bank/wallet (enter yourself) {currency}': (
    'Bank/wallet mein para paisa (khud likhein) {currency}',
    'بینک/والٹ میں پڑا پیسہ (خود لکھیں) {currency}',
  ),
  'Gold (grams)': ('Sona (gram)', 'سونا (گرام)'),
  'Gold rate / gram {currency}': (
    'Sona rate / gram {currency}',
    'سونا ریٹ / گرام {currency}',
  ),
  'Silver (grams)': ('Chandi (gram)', 'چاندی (گرام)'),
  'Silver rate / gram {currency}': (
    'Chandi rate / gram {currency}',
    'چاندی ریٹ / گرام {currency}',
  ),
  'Business inventory / stock {currency}': (
    'Business inventory / stock {currency}',
    'کاروباری سامان / اسٹاک {currency}',
  ),
  'To receive (loans expected back) {currency}': (
    'Lene hain (udhar jo milne ki umeed hai) {currency}',
    'لینے ہیں (ادھار جو ملنے کی امید ہے) {currency}',
  ),
  'Investments {currency}': (
    'Investments {currency}',
    'سرمایہ کاری {currency}',
  ),
  'Debt / to pay (subtracted) {currency}': (
    'Qarz / dene hain (minus hoga) {currency}',
    'قرض / دینے ہیں (منہا ہوگا) {currency}',
  ),
  'Set': ('Set karein', 'مقرر کریں'),
  'Nisab (gold 87.48g)': ('Nisab (sona 87.48g)', 'نصاب (سونا 87.48g)'),
  'Nisab (silver 612.36g)': ('Nisab (chandi 612.36g)', 'نصاب (چاندی 612.36g)'),
  'Enter rate': ('Rate likhein', 'ریٹ لکھیں'),
  'Enter the gold rate per gram for nisab, then the calculation will run.': (
    'Nisab ke liye sonay ka rate per gram likhein, phir hisaab hoga.',
    'نصاب کے لیے سونے کا ریٹ فی گرام لکھیں، پھر حساب ہوگا۔',
  ),
  'Enter the silver rate per gram for nisab, then the calculation will run.': (
    'Nisab ke liye chandi ka rate per gram likhein, phir hisaab hoga.',
    'نصاب کے لیے چاندی کا ریٹ فی گرام لکھیں، پھر حساب ہوگا۔',
  ),
  'Zakat becomes obligatory when wealth stays at or above nisab for a full lunar year (haul). Home, car and personal-use items are not included. Schools differ on gold/silver jewellery (Hanafi: zakat applies). This is only a calculator, not a fatwa — please confirm with a scholar.':
      (
        'Zakat tab farz hoti hai jab maal nisab par ya us se zyada aik mukammal chand saal (haul) rahe. Ghar, gaari aur zaati istemaal ki cheezein shamil nahi. Sona/chandi ke zevar par mazahib mein ikhtilaf hai (Hanafi mein zakat hai). Ye sirf calculator hai, fatwa nahi — tasdeeq ke liye kisi aalim se zaroor poochh lein.',
        'زکوٰۃ تب فرض ہوتی ہے جب مال نصاب پر یا اس سے زیادہ ایک مکمل قمری سال (حول) رہے۔ گھر، گاڑی اور ذاتی استعمال کی چیزیں شامل نہیں۔ سونا/چاندی کے زیور پر مذاہب میں اختلاف ہے (حنفی میں زکوٰۃ ہے)۔ یہ صرف کیلکولیٹر ہے، فتویٰ نہیں — تصدیق کے لیے کسی عالم سے ضرور پوچھ لیں۔',
      ),
  'Net {net} · nisab {nisab} ({basis})': (
    'Net {net} · nisab {nisab} ({basis})',
    'خالص {net} · نصاب {nisab} ({basis})',
  ),
  'Below nisab': ('Nisab se kam', 'نصاب سے کم'),
  'Edit budget': ('Budget edit karein', 'بجٹ ترمیم کریں'),
  'Edit goal': ('Goal edit karein', 'ہدف ترمیم کریں'),
  'Not set': ('Set nahi', 'مقرر نہیں'),
  '{spent} of {limit} this month · rollover on': (
    'Is mahine {limit} mein se {spent} · rollover on',
    'اس مہینے {limit} میں سے {spent} · رول اوور آن',
  ),
  '{spent} of {limit} this month': (
    'Is mahine {limit} mein se {spent}',
    'اس مہینے {limit} میں سے {spent}',
  ),
  '{saved} of {target}': (
    '{target} mein se {saved}',
    '{target} میں سے {saved}',
  ),
  'by {date}': ('{date} tak', '{date} تک'),
  'pace {amount}/month': ('pace {amount}/mahina', 'رفتار {amount}/مہینہ'),
  'paused': ('ruka hua', 'رکا ہوا'),
  'Confirmed': ('Pakka', 'پکا'),
  'Detected — please confirm': (
    'Mila hai — confirm karein',
    'ملا ہے — تصدیق کریں',
  ),
  'Paid': ('Ada ho gaya', 'ادا ہو گیا'),
  '{cadence} · due {date} · {state}': (
    '{cadence} · due {date} · {state}',
    '{cadence} · واجب {date} · {state}',
  ),
  'Quarterly': ('Har 3 mahine', 'ہر 3 مہینے'),
  'Once': ('Aik dafa', 'ایک دفعہ'),
  'Guest mode': ('Guest mode', 'مہمان موڈ'),
  'Guest data stays on this device. Log in to sync it to your account.': (
    'Guest data isi device par rehta hai. Account se sync karne ke liye log in karein.',
    'مہمان ڈیٹا اسی ڈیوائس پر رہتا ہے۔ اکاؤنٹ سے ہم آہنگ کرنے کے لیے لاگ ان کریں۔',
  ),
  'Data is stored on this device. Cloud sync is not connected in this build.': (
    'Data isi device par hai. Is build mein cloud sync connected nahi hai.',
    'ڈیٹا اسی ڈیوائس پر ہے۔ اس بلڈ میں کلاؤڈ ہم آہنگی منسلک نہیں ہے۔',
  ),
  '{email} · {status}': ('{email} · {status}', '{email} · {status}'),
  'Email verified': ('Email verified hai', 'ای میل تصدیق شدہ ہے'),
  'Email not verified yet': (
    'Email abhi verified nahi',
    'ای میل ابھی تصدیق شدہ نہیں',
  ),
  'Google and email': ('Google aur email', 'Google اور ای میل'),
  'Email connected · link Google': (
    'Email connected hai · Google link karein',
    'ای میل منسلک ہے · Google جوڑیں',
  ),
  'Deleted items can come back from here for 30 days': (
    'Delete cheezein 30 din tak yahan se wapas aa sakti hain',
    'حذف شدہ چیزیں 30 دن تک یہاں سے واپس آ سکتی ہیں',
  ),
  '{count} deleted item(s) — you can restore them': (
    '{count} delete item — wapas la sakte hain',
    '{count} حذف شدہ اشیاء — واپس لا سکتے ہیں',
  ),
  'Delete all my data': (
    'Mera saara data delete karein',
    'میرا سارا ڈیٹا حذف کریں',
  ),
  'Delete data on this device': (
    'Is device ka data delete karein',
    'اس ڈیوائس کا ڈیٹا حذف کریں',
  ),
  'Permanently removes guest data from this device': (
    'Guest data is device se hamesha ke liye hata deta hai',
    'مہمان ڈیٹا اس ڈیوائس سے ہمیشہ کے لیے ہٹا دیتا ہے',
  ),
  'Clears this device only — cloud data stays and downloads again on sync': (
    'Sirf ye device saaf hota hai — cloud data rehta hai aur sync par dobara download ho jata hai',
    'صرف یہ ڈیوائس صاف ہوتی ہے — کلاؤڈ ڈیٹا رہتا ہے اور ہم آہنگی پر دوبارہ ڈاؤن لوڈ ہو جاتا ہے',
  ),
  'Clear data on this device?': (
    'Is device ka data saaf karein?',
    'اس ڈیوائس کا ڈیٹا صاف کریں؟',
  ),
  'Delete all data on this device?': (
    'Is device ka saara data delete karein?',
    'اس ڈیوائس کا سارا ڈیٹا حذف کریں؟',
  ),
  'The copy on this device will be cleared and downloaded again from your account. Nothing is deleted from the cloud.':
      (
        'Is device wali copy saaf ho kar account se dobara download ho jayegi. Cloud se kuch delete nahi hoga.',
        'اس ڈیوائس والی کاپی صاف ہو کر اکاؤنٹ سے دوبارہ ڈاؤن لوڈ ہو جائے گی۔ کلاؤڈ سے کچھ حذف نہیں ہوگا۔',
      ),
  'Transactions, budgets, goals, bills and ledger entries stored locally will be permanently removed. Guest data has no cloud copy, so this cannot be undone.':
      (
        'Yahan rakhe transactions, budget, goal, bill aur khata entries hamesha ke liye hat jayenge. Guest data ki cloud copy nahi hoti, is liye ye wapas nahi ho sakta.',
        'یہاں رکھے لین دین، بجٹ، اہداف، بل اور کھاتہ اندراجات ہمیشہ کے لیے ہٹ جائیں گے۔ مہمان ڈیٹا کی کلاؤڈ کاپی نہیں ہوتی، اس لیے یہ واپس نہیں ہو سکتا۔',
      ),
  'Clear and re-download': (
    'Saaf karke dobara download karein',
    'صاف کر کے دوبارہ ڈاؤن لوڈ کریں',
  ),
  'Delete everything': ('Sab delete karein', 'سب حذف کریں'),
  'Link Google to this account': (
    'Google is account se link karein',
    'Google اس اکاؤنٹ سے جوڑیں',
  ),
  'Available — log in with Google': (
    'Available hai — Google se log in karein',
    'دستیاب ہے — Google سے لاگ ان کریں',
  ),
  'Not connected': ('Connected nahi hai', 'منسلک نہیں ہے'),
  'Available — log in or create account': (
    'Available hai — log in karein ya account banayein',
    'دستیاب ہے — لاگ ان کریں یا اکاؤنٹ بنائیں',
  ),
  'Not set up — you sign in with Google': (
    'Set nahi hai — aap Google se sign in karte hain',
    'مقرر نہیں ہے — آپ Google سے سائن ان کرتے ہیں',
  ),
  'Connected · {email}': ('Connected hai · {email}', 'منسلک ہے · {email}'),
  'What is stored, and where': (
    'Kya rakha jata hai, aur kahan',
    'کیا رکھا جاتا ہے، اور کہاں',
  ),
  'Guest mode: everything stays on this device. Signed in: your transactions, categories, budgets, goals, bills, Udhar Khata and preferences sync to your own Supabase account, protected by row-level security so only your account can read them. There is no bank connection. Passwords are handled only by Supabase Auth and are never stored or logged by the app.':
      (
        'Guest mode: sab kuch isi device par rehta hai. Sign in hon to transactions, categories, budget, goal, bill, Udhar Khata aur tarjeehat aapke apne Supabase account par sync hote hain, row-level security ke saath taake sirf aapka account parh sake. Koi bank connection nahi hai. Password sirf Supabase Auth sambhalta hai, app kabhi store ya log nahi karti.',
        'مہمان موڈ: سب کچھ اسی ڈیوائس پر رہتا ہے۔ سائن ان ہوں تو لین دین، کیٹیگریز، بجٹ، اہداف، بل، ادھار کھاتہ اور ترجیحات آپ کے اپنے Supabase اکاؤنٹ پر ہم آہنگ ہوتے ہیں، قطار سطح کی حفاظت کے ساتھ تاکہ صرف آپ کا اکاؤنٹ پڑھ سکے۔ کوئی بینک کنکشن نہیں ہے۔ پاس ورڈ صرف Supabase Auth سنبھالتا ہے، ایپ کبھی محفوظ یا لاگ نہیں کرتی۔',
      ),
  'AI and Gemini': ('AI aur Gemini', 'AI اور Gemini'),
  'The AI assistant is not a financial adviser; it only helps you understand your own records. Signed in, AI chat goes through our server (a Supabase Edge Function): the Gemini key lives only on the server, never in the app. A compact summary of your balances, totals, budgets, goals, bills, Udhar Khata balances and recent transactions is sent via the server to Google to answer or to parse a message — never your email, date of birth, passwords, or transaction notes. There is a daily AI limit per account. In guest mode, answers and parsing are calculated on-device. On Google\'s free tier, content may be used to improve their products. Sending a chat message adds the entry immediately, with Undo/Edit on the confirmation card. Voice input uses the microphone only when you tap Speak.':
      (
        'AI assistant maali mashwara dene wala nahi hai; sirf apne records samajhne mein madad karta hai. Sign in hon to AI chat hamare server (Supabase Edge Function) se jati hai: Gemini key sirf server par hai, app mein kabhi nahi. Balance, kul raqam, budget, goal, bill, Udhar Khata balance aur haal ke transactions ka mukhtasar khulasa server ke zariye Google ko jawab ya message samajhne ke liye bheja jata hai — email, tareekh-e-paidaish, password ya transaction notes kabhi nahi. Har account ki roz ki AI limit hai. Guest mode mein jawab aur parsing device par hoti hai. Google ke free tier par content unki products behtar karne ke liye use ho sakta hai. Chat message bhejte hi entry add ho jati hai, card par Undo/Edit hota hai. Voice input microphone sirf tab use karta hai jab aap Bolain dabayein.',
        'AI معاون مالی مشورہ دینے والا نہیں ہے؛ صرف اپنے ریکارڈ سمجھنے میں مدد کرتا ہے۔ سائن ان ہوں تو AI چیٹ ہمارے سرور (Supabase Edge Function) سے جاتی ہے: Gemini کلید صرف سرور پر ہے، ایپ میں کبھی نہیں۔ بیلنس، کل رقم، بجٹ، اہداف، بل، ادھار کھاتہ بیلنس اور حالیہ لین دین کا مختصر خلاصہ سرور کے ذریعے Google کو جواب یا پیغام سمجھنے کے لیے بھیجا جاتا ہے — ای میل، تاریخ پیدائش، پاس ورڈ یا لین دین نوٹس کبھی نہیں۔ ہر اکاؤنٹ کی روز کی AI حد ہے۔ مہمان موڈ میں جواب اور تجزیہ ڈیوائس پر ہوتا ہے۔ Google کے مفت درجے پر مواد ان کی مصنوعات بہتر کرنے کے لیے استعمال ہو سکتا ہے۔ چیٹ پیغام بھیجتے ہی اندراج شامل ہو جاتا ہے، کارڈ پر واپس کریں/ترمیم ہوتا ہے۔ آواز ان پٹ مائیکروفون صرف تب استعمال کرتا ہے جب آپ بولیں دبائیں۔',
      ),
  'Your controls': ('Aapke controls', 'آپ کے کنٹرولز'),
  'Export: Profile → Export my data downloads a full JSON backup or a transactions CSV as a file you can keep or share.\n\nDelete on this device: Profile → Delete data on this device wipes the local copy only; signed-in cloud data stays and will sync back.\n\nDelete account: Profile → Delete account permanently deletes your account and all synced data from the server and clears this account from the device. It cannot be undone, so export first if you want a copy.':
      (
        'Export: Profile → Mera data export karein se mukammal JSON backup ya transactions CSV file download hoti hai jo rakh ya share kar sakte hain.\n\nIs device se delete: Profile → Is device ka data delete karein sirf yahan wali copy saaf karta hai; sign-in cloud data rehta hai aur wapas sync ho jayega.\n\nAccount delete: Profile → Account delete karein aapka account aur saara synced data server se hamesha ke liye delete karke ye account device se bhi saaf kar deta hai. Ye wapas nahi ho sakta, copy chahiye to pehle export kar lein.',
        'برآمد: پروفائل → میرا ڈیٹا برآمد کریں سے مکمل JSON بیک اپ یا لین دین CSV فائل ڈاؤن لوڈ ہوتی ہے جو رکھ یا شیئر کر سکتے ہیں۔\n\nاس ڈیوائس سے حذف: پروفائل → اس ڈیوائس کا ڈیٹا حذف کریں صرف یہاں والی کاپی صاف کرتا ہے؛ سائن ان کلاؤڈ ڈیٹا رہتا ہے اور واپس ہم آہنگ ہو جائے گا۔\n\nاکاؤنٹ حذف: پروفائل → اکاؤنٹ حذف کریں آپ کا اکاؤنٹ اور سارا ہم آہنگ ڈیٹا سرور سے ہمیشہ کے لیے حذف کر کے یہ اکاؤنٹ ڈیوائس سے بھی صاف کر دیتا ہے۔ یہ واپس نہیں ہو سکتا، کاپی چاہیے تو پہلے برآمد کر لیں۔',
      ),
  'Check the details you entered and try again.': (
    'Jo tafseel likhi hai wo check karke dobara try karein.',
    'جو تفصیل لکھی ہے وہ دیکھ کر دوبارہ کوشش کریں۔',
  ),
  'Current password verified.': (
    'Maujooda password verify ho gaya.',
    'موجودہ پاس ورڈ تصدیق ہو گیا۔',
  ),
  'Email sign-up is not available right now. Please try again later.': (
    'Email sign-up abhi available nahi hai. Baad mein try karein.',
    'ای میل سائن اپ ابھی دستیاب نہیں ہے۔ بعد میں کوشش کریں۔',
  ),
  'Enter a valid email address.': (
    'Sahi email address likhein.',
    'درست ای میل ایڈریس لکھیں۔',
  ),
  'For your security, sign out and sign in again, then retry this change.': (
    'Apni hifazat ke liye sign out karke dobara sign in karein, phir ye tabdeeli try karein.',
    'اپنی حفاظت کے لیے سائن آؤٹ کر کے دوبارہ سائن ان کریں، پھر یہ تبدیلی آزمائیں۔',
  ),
  'Google has been disconnected from this account.': (
    'Google is account se disconnect ho gaya hai.',
    'Google اس اکاؤنٹ سے منقطع ہو گیا ہے۔',
  ),
  'Google is not connected to this account.': (
    'Google is account se connected nahi hai.',
    'Google اس اکاؤنٹ سے منسلک نہیں ہے۔',
  ),
  'Google is your only sign-in method, so it cannot be removed. Add email and password first.':
      (
        'Google aapka wahid sign-in tareeqa hai, is liye hataya nahi ja sakta. Pehle email aur password add karein.',
        'Google آپ کا واحد سائن ان طریقہ ہے، اس لیے ہٹایا نہیں جا سکتا۔ پہلے ای میل اور پاس ورڈ شامل کریں۔',
      ),
  'Google sign-in did not complete. Please try again.': (
    'Google sign-in mukammal nahi hua. Dobara try karein.',
    'Google سائن ان مکمل نہیں ہوا۔ دوبارہ کوشش کریں۔',
  ),
  'Google sign-in did not return a token. If you are testing a developer build, check the Google client IDs and SHA-1 fingerprint (docs/PHASE_4_SETUP.md).':
      (
        'Google sign-in se token nahi mila. Developer build test kar rahe hain to Google client IDs aur SHA-1 fingerprint check karein (docs/PHASE_4_SETUP.md).',
        'Google سائن ان سے ٹوکن نہیں ملا۔ ڈویلپر بلڈ آزما رہے ہیں تو Google کلائنٹ IDs اور SHA-1 فنگر پرنٹ دیکھیں (docs/PHASE_4_SETUP.md)۔',
      ),
  'Google sign-in is not available on this device right now.': (
    'Google sign-in is device par abhi available nahi hai.',
    'Google سائن ان اس ڈیوائس پر ابھی دستیاب نہیں ہے۔',
  ),
  'Google sign-in is not configured correctly. If you are testing a developer build, check the Google client IDs, package name, and SHA-1 fingerprint (docs/PHASE_4_SETUP.md).':
      (
        'Google sign-in sahi configure nahi hai. Developer build test kar rahe hain to Google client IDs, package name aur SHA-1 fingerprint check karein (docs/PHASE_4_SETUP.md).',
        'Google سائن ان درست ترتیب نہیں ہے۔ ڈویلپر بلڈ آزما رہے ہیں تو Google کلائنٹ IDs، پیکیج نام اور SHA-1 فنگر پرنٹ دیکھیں (docs/PHASE_4_SETUP.md)۔',
      ),
  'If an account exists for that email, a password reset link is on its way. Check your inbox and spam folder.':
      (
        'Agar us email ka account hai to password reset link aa raha hai. Inbox aur spam folder dekhein.',
        'اگر اس ای میل کا اکاؤنٹ ہے تو پاس ورڈ ری سیٹ لنک آ رہا ہے۔ ان باکس اور سپام فولڈر دیکھیں۔',
      ),
  'If that email needs verification, a new link is on its way. Check your inbox and spam folder.':
      (
        'Agar us email ko verification chahiye to naya link aa raha hai. Inbox aur spam folder dekhein.',
        'اگر اس ای میل کو تصدیق چاہیے تو نیا لنک آ رہا ہے۔ ان باکس اور سپام فولڈر دیکھیں۔',
      ),
  'If you already have an account, log in instead — or reset your password if you have forgotten it.':
      (
        'Agar pehle se account hai to log in karein — ya password bhool gaye hain to reset kar lein.',
        'اگر پہلے سے اکاؤنٹ ہے تو لاگ ان کریں — یا پاس ورڈ بھول گئے ہیں تو ری سیٹ کر لیں۔',
      ),
  'If you already have an account, log in instead.': (
    'Agar pehle se account hai to log in karein.',
    'اگر پہلے سے اکاؤنٹ ہے تو لاگ ان کریں۔',
  ),
  'Linking Google did not complete. Please try again.': (
    'Google link mukammal nahi hua. Dobara try karein.',
    'Google جوڑنا مکمل نہیں ہوا۔ دوبارہ کوشش کریں۔',
  ),
  'Linking sign-in methods is not enabled yet. If you are testing a developer build, enable manual linking in the Supabase dashboard (docs/PHASE_4_SETUP.md).':
      (
        'Sign-in tareeqe link karna abhi on nahi hai. Developer build test kar rahe hain to Supabase dashboard mein manual linking on karein (docs/PHASE_4_SETUP.md).',
        'سائن ان طریقے جوڑنا ابھی آن نہیں ہے۔ ڈویلپر بلڈ آزما رہے ہیں تو Supabase ڈیش بورڈ میں دستی جوڑ آن کریں (docs/PHASE_4_SETUP.md)۔',
      ),
  'New accounts are not open right now. Please try again later.': (
    'Naye account abhi nahi ban rahe. Baad mein try karein.',
    'نئے اکاؤنٹ ابھی نہیں بن رہے۔ بعد میں کوشش کریں۔',
  ),
  'No connection. Check your internet and try again — your local data is unaffected.':
      (
        'Connection nahi hai. Internet check karke dobara try karein — yahan wala data mehfooz hai.',
        'کنکشن نہیں ہے۔ انٹرنیٹ دیکھ کر دوبارہ کوشش کریں — یہاں والا ڈیٹا محفوظ ہے۔',
      ),
  'Phone sign-in is not available right now. Please try again later.': (
    'Phone sign-in abhi available nahi hai. Baad mein try karein.',
    'فون سائن ان ابھی دستیاب نہیں ہے۔ بعد میں کوشش کریں۔',
  ),
  'Please verify your email first — use the link we sent you, or resend it below.':
      (
        'Pehle email verify karein — jo link bheja tha wo use karein, ya neeche se dobara mangwayein.',
        'پہلے ای میل تصدیق کریں — جو لنک بھیجا تھا وہ استعمال کریں، یا نیچے سے دوبارہ منگوائیں۔',
      ),
  'Sign in again before changing your password.': (
    'Password badalne se pehle dobara sign in karein.',
    'پاس ورڈ بدلنے سے پہلے دوبارہ سائن ان کریں۔',
  ),
  'Sign in first, then link Google.': (
    'Pehle sign in karein, phir Google link karein.',
    'پہلے سائن ان کریں، پھر Google جوڑیں۔',
  ),
  'Sign in first, then try again.': (
    'Pehle sign in karein, phir dobara try karein.',
    'پہلے سائن ان کریں، پھر دوبارہ کوشش کریں۔',
  ),
  'Sign-in did not complete. Please try again.': (
    'Sign-in mukammal nahi hua. Dobara try karein.',
    'سائن ان مکمل نہیں ہوا۔ دوبارہ کوشش کریں۔',
  ),
  'Sign-in is not configured correctly. If you are testing a developer build, check that SUPABASE_URL and the anon/publishable key come from the same Supabase project.':
      (
        'Sign-in sahi configure nahi hai. Developer build test kar rahe hain to check karein ke SUPABASE_URL aur anon/publishable key aik hi Supabase project se hain.',
        'سائن ان درست ترتیب نہیں ہے۔ ڈویلپر بلڈ آزما رہے ہیں تو دیکھیں کہ SUPABASE_URL اور anon/publishable کلید ایک ہی Supabase منصوبے سے ہیں۔',
      ),
  'Something went wrong. Please check your connection and try again.': (
    'Kuch ghalat ho gaya. Connection check karke dobara try karein.',
    'کچھ غلط ہو گیا۔ کنکشن دیکھ کر دوبارہ کوشش کریں۔',
  ),
  'Thank you — your account is ready.': (
    'Shukriya — aapka account tayyar hai.',
    'شکریہ — آپ کا اکاؤنٹ تیار ہے۔',
  ),
  'That email and password do not match. Check both and try again, or reset your password.':
      (
        'Email aur password match nahi karte. Dono check karke dobara try karein, ya password reset kar lein.',
        'ای میل اور پاس ورڈ میل نہیں کھاتے۔ دونوں دیکھ کر دوبارہ کوشش کریں، یا پاس ورڈ ری سیٹ کر لیں۔',
      ),
  'That link has expired or was already used. Request a new one and try again.':
      (
        'Wo link expire ho gaya hai ya pehle use ho chuka hai. Naya mangwa kar dobara try karein.',
        'وہ لنک ختم ہو گیا ہے یا پہلے استعمال ہو چکا ہے۔ نیا منگوا کر دوبارہ کوشش کریں۔',
      ),
  'That password is too weak. Use at least 8 characters with a mix of letters and numbers.':
      (
        'Password kamzor hai. Kam az kam 8 characters, harf aur number mila kar use karein.',
        'پاس ورڈ کمزور ہے۔ کم از کم 8 حروف، حرف اور عدد ملا کر استعمال کریں۔',
      ),
  'That sign-in method cannot be removed from this account.': (
    'Wo sign-in tareeqa is account se hataya nahi ja sakta.',
    'وہ سائن ان طریقہ اس اکاؤنٹ سے ہٹایا نہیں جا سکتا۔',
  ),
  'The security check could not be completed. Please try again in a moment.': (
    'Security check mukammal nahi ho saka. Thori der mein dobara try karein.',
    'حفاظتی جانچ مکمل نہیں ہو سکی۔ تھوڑی دیر میں دوبارہ کوشش کریں۔',
  ),
  'The sign-in link is not configured correctly. If you are testing a developer build, check the Redirect URLs in the Supabase dashboard.':
      (
        'Sign-in link sahi configure nahi hai. Developer build test kar rahe hain to Supabase dashboard mein Redirect URLs check karein.',
        'سائن ان لنک درست ترتیب نہیں ہے۔ ڈویلپر بلڈ آزما رہے ہیں تو Supabase ڈیش بورڈ میں Redirect URLs دیکھیں۔',
      ),
  'The sign-in service is having trouble. Please try again in a few minutes.': (
    'Sign-in service mein masla hai. Kuch minute mein dobara try karein.',
    'سائن ان سروس میں مسئلہ ہے۔ کچھ منٹ میں دوبارہ کوشش کریں۔',
  ),
  'This account cannot sign in right now. If you think this is a mistake, please contact support.':
      (
        'Ye account abhi sign in nahi kar sakta. Agar ye ghalti lagti hai to support se rabta karein.',
        'یہ اکاؤنٹ ابھی سائن ان نہیں کر سکتا۔ اگر یہ غلطی لگتی ہے تو معاونت سے رابطہ کریں۔',
      ),
  'Too many attempts for now. Wait a few minutes and try again.': (
    'Abhi bohat zyada koshishein ho gayi hain. Kuch minute ruk kar dobara try karein.',
    'ابھی بہت زیادہ کوششیں ہو گئی ہیں۔ کچھ منٹ رک کر دوبارہ کوشش کریں۔',
  ),
  'We cannot send email to that address yet. While the app is in testing, sign up with an email that belongs to the project team, or set up custom email sending first.':
      (
        'Us address par abhi email nahi bhej sakte. App testing mein hai, project team wali email se sign up karein, ya pehle custom email sending set karein.',
        'اس ایڈریس پر ابھی ای میل نہیں بھیج سکتے۔ ایپ آزمائش میں ہے، منصوبہ ٹیم والی ای میل سے سائن اپ کریں، یا پہلے کسٹم ای میل بھیجنا مقرر کریں۔',
      ),
  'You are not signed in, so there is no account to delete.': (
    'Aap sign in nahi hain, is liye delete karne ke liye koi account nahi hai.',
    'آپ سائن ان نہیں ہیں، اس لیے حذف کرنے کے لیے کوئی اکاؤنٹ نہیں ہے۔',
  ),
  'You have signed out. Your local data stays on this device.': (
    'Aap sign out ho gaye hain. Yahan wala data isi device par rehta hai.',
    'آپ سائن آؤٹ ہو گئے ہیں۔ یہاں والا ڈیٹا اسی ڈیوائس پر رہتا ہے۔',
  ),
  'Your account has been deleted.': (
    'Aapka account delete ho gaya hai.',
    'آپ کا اکاؤنٹ حذف ہو گیا ہے۔',
  ),
  'Your current password is incorrect. Nothing was changed.': (
    'Maujooda password ghalat hai. Kuch nahi badla.',
    'موجودہ پاس ورڈ غلط ہے۔ کچھ نہیں بدلا۔',
  ),
  'Your new password must be different from your current one.': (
    'Naya password maujooda se alag hona chahiye.',
    'نیا پاس ورڈ موجودہ سے الگ ہونا چاہیے۔',
  ),
  'Your password has been updated. Other sessions may need to sign in again.': (
    'Password update ho gaya hai. Doosri jagah dobara sign in karna par sakta hai.',
    'پاس ورڈ تازہ ہو گیا ہے۔ دوسری جگہ دوبارہ سائن ان کرنا پڑ سکتا ہے۔',
  ),
  'Your session has expired. Please sign in again.': (
    'Session expire ho gaya hai. Dobara sign in karein.',
    'سیشن ختم ہو گیا ہے۔ دوبارہ سائن ان کریں۔',
  ),
  'Confirm the change from the email sent to {email}. Your current email stays active until you confirm.':
      (
        '{email} par bheji email se tabdeeli confirm karein. Confirm karne tak maujooda email chalti rahegi.',
        '{email} پر بھیجی ای میل سے تبدیلی تصدیق کریں۔ تصدیق کرنے تک موجودہ ای میل چلتی رہے گی۔',
      ),
  '{provider} is not connected yet. You can use the app in guest mode — your data stays on this device.':
      (
        '{provider} abhi connected nahi hai. App guest mode mein use kar sakte hain — data isi device par rehta hai.',
        '{provider} ابھی منسلک نہیں ہے۔ ایپ مہمان موڈ میں استعمال کر سکتے ہیں — ڈیٹا اسی ڈیوائس پر رہتا ہے۔',
      ),
  'Check {email} for a verification link, then come back and log in. If you already have an account, log in instead.':
      (
        '{email} par verification link dekhein, phir wapas aa kar log in karein. Agar pehle se account hai to log in karein.',
        '{email} پر تصدیقی لنک دیکھیں، پھر واپس آ کر لاگ ان کریں۔ اگر پہلے سے اکاؤنٹ ہے تو لاگ ان کریں۔',
      ),
  'Google sign-in': ('Google sign-in', 'Google سائن ان'),
  'Email sign-in': ('Email sign-in', 'ای میل سائن ان'),
  'Email sign-up': ('Email sign-up', 'ای میل سائن اپ'),
  'Phone sign-in': ('Phone sign-in', 'فون سائن ان'),
  'Account setup': ('Account setup', 'اکاؤنٹ ترتیب'),
  'Verification email': ('Verification email', 'تصدیقی ای میل'),
  'Password reset email': ('Password reset email', 'پاس ورڈ ری سیٹ ای میل'),
  'Password change': ('Password tabdeeli', 'پاس ورڈ تبدیلی'),
  'Email change': ('Email tabdeeli', 'ای میل تبدیلی'),
  'Account sign-out': ('Account sign-out', 'اکاؤنٹ سائن آؤٹ'),
  'Account deletion': ('Account delete karna', 'اکاؤنٹ حذف کرنا'),
  'A sync column is missing in the database. Apply migrations 09+10+12 in the Supabase SQL Editor — see docs/PHASE_9_SETUP.md. Your data is safe on this device.':
      (
        'Database mein sync column kam hai. Supabase SQL Editor mein migrations 09+10+12 lagayein — docs/PHASE_9_SETUP.md dekhein. Data isi device par mehfooz hai.',
        'ڈیٹا بیس میں ہم آہنگی کالم کم ہے۔ Supabase SQL ایڈیٹر میں مائیگریشنز 09+10+12 لگائیں — docs/PHASE_9_SETUP.md دیکھیں۔ ڈیٹا اسی ڈیوائس پر محفوظ ہے۔',
      ),
  'Sync failed in the database. Your data is safe on this device and will retry.':
      (
        'Database mein sync fail ho gaya. Data isi device par mehfooz hai, dobara try hoga.',
        'ڈیٹا بیس میں ہم آہنگی ناکام ہو گئی۔ ڈیٹا اسی ڈیوائس پر محفوظ ہے، دوبارہ کوشش ہوگی۔',
      ),
  'Sync failed unexpectedly. Your data is safe on this device and will retry.':
      (
        'Sync achanak fail ho gaya. Data isi device par mehfooz hai, dobara try hoga.',
        'ہم آہنگی اچانک ناکام ہو گئی۔ ڈیٹا اسی ڈیوائس پر محفوظ ہے، دوبارہ کوشش ہوگی۔',
      ),
  'Sync hit a data link problem (a record points at an account or category the database does not have). Your data is safe on this device.':
      (
        'Sync mein data link ka masla aaya (aik record aise account ya category ki taraf hai jo database mein nahi). Data isi device par mehfooz hai.',
        'ہم آہنگی میں ڈیٹا لنک کا مسئلہ آیا (ایک ریکارڈ ایسے اکاؤنٹ یا کیٹیگری کی طرف ہے جو ڈیٹا بیس میں نہیں)۔ ڈیٹا اسی ڈیوائس پر محفوظ ہے۔',
      ),
  'Sync tables were not found in the database. Apply migrations 09+10 in the Supabase SQL Editor — see docs/PHASE_9_SETUP.md. Your data is safe on this device.':
      (
        'Database mein sync tables nahi milein. Supabase SQL Editor mein migrations 09+10 lagayein — docs/PHASE_9_SETUP.md dekhein. Data isi device par mehfooz hai.',
        'ڈیٹا بیس میں ہم آہنگی ٹیبلز نہیں ملیں۔ Supabase SQL ایڈیٹر میں مائیگریشنز 09+10 لگائیں — docs/PHASE_9_SETUP.md دیکھیں۔ ڈیٹا اسی ڈیوائس پر محفوظ ہے۔',
      ),
  'Sync was blocked by database permissions (row-level security). Your data is safe on this device; this usually means the database policies need checking.':
      (
        'Database permissions (row-level security) ne sync rok diya. Data isi device par mehfooz hai; aam tor par database policies check karni hoti hain.',
        'ڈیٹا بیس اجازتوں (قطار سطح کی حفاظت) نے ہم آہنگی روک دی۔ ڈیٹا اسی ڈیوائس پر محفوظ ہے؛ عام طور پر ڈیٹا بیس پالیسیاں دیکھنی ہوتی ہیں۔',
      ),
  'You appear to be offline. Changes are saved on this device and will sync when you are back online.':
      (
        'Lagta hai internet nahi hai. Tabdeeliyan isi device par save hain, online hote hi sync ho jayengi.',
        'لگتا ہے انٹرنیٹ نہیں ہے۔ تبدیلیاں اسی ڈیوائس پر محفوظ ہیں، آن لائن ہوتے ہی ہم آہنگ ہو جائیں گی۔',
      ),
  'Your transactions are synced. {sections} will sync after the pending migrations are applied in Supabase (see the phase setup guides). Until then they are saved safely on this device.':
      (
        'Transactions sync ho gaye hain. {sections} Supabase mein baqi migrations lagne ke baad sync honge (phase setup guides dekhein). Tab tak isi device par mehfooz hain.',
        'لین دین ہم آہنگ ہو گیا ہے۔ {sections} Supabase میں باقی مائیگریشنز لگنے کے بعد ہم آہنگ ہوں گے (مرحلہ سیٹ اپ گائیڈز دیکھیں)۔ تب تک اسی ڈیوائس پر محفوظ ہیں۔',
      ),
  'Budgets, goals and bills': ('Budget, goal aur bill', 'بجٹ، اہداف اور بل'),
  'Committee, zakat and upcoming ledger entries': (
    'Committee, zakat aur aanay walay khata entries',
    'کمیٹی، زکوٰۃ اور آنے والے کھاتہ اندراجات',
  ),
  ' and ': (' aur ', ' اور '),
  'On this device only': ('Sirf isi device par', 'صرف اسی ڈیوائس پر'),
  'Preparing sync…': ('Sync tayyar ho raha hai…', 'ہم آہنگی تیار ہو رہی ہے…'),
  'Log in to back up your transactions to your account.': (
    'Transactions account par backup karne ke liye log in karein.',
    'لین دین اکاؤنٹ پر بیک اپ کرنے کے لیے لاگ ان کریں۔',
  ),
  'Cloud sync not connected': (
    'Cloud sync connected nahi hai',
    'کلاؤڈ ہم آہنگی منسلک نہیں ہے',
  ),
  'This build has no backend configuration.': (
    'Is build mein backend configuration nahi hai.',
    'اس بلڈ میں بیک اینڈ ترتیب نہیں ہے۔',
  ),
  'Syncing…': ('Sync ho raha hai…', 'ہم آہنگ ہو رہا ہے…'),
  'Transactions and preferences.': (
    'Transactions aur tarjeehat.',
    'لین دین اور ترجیحات۔',
  ),
  'Synced': ('Sync ho gaya', 'ہم آہنگ ہو گیا'),
  'Transactions and preferences are backed up.': (
    'Transactions aur tarjeehat backup ho gaye hain.',
    'لین دین اور ترجیحات بیک اپ ہو گئے ہیں۔',
  ),
  'Last synced {time} · {count} pending': (
    'Aakhri sync {time} · {count} baqi',
    'آخری ہم آہنگی {time} · {count} باقی',
  ),
  'Last synced {time}': ('Aakhri sync {time}', 'آخری ہم آہنگی {time}'),
  'Synced — one step left': (
    'Sync ho gaya — aik qadam baqi',
    'ہم آہنگ ہو گیا — ایک قدم باقی',
  ),
  'Apply migrations 09+10 in Supabase to sync budgets, goals, bills and Udhar Khata.':
      (
        'Budget, goal, bill aur Udhar Khata sync karne ke liye Supabase mein migrations 09+10 lagayein.',
        'بجٹ، اہداف، بل اور ادھار کھاتہ ہم آہنگ کرنے کے لیے Supabase میں مائیگریشنز 09+10 لگائیں۔',
      ),
  'Offline — will sync later': (
    'Offline hai — baad mein sync hoga',
    'آف لائن ہے — بعد میں ہم آہنگ ہوگا',
  ),
  'Changes are saved on this device and will sync when you are back online.': (
    'Tabdeeliyan isi device par save hain, online hote hi sync ho jayengi.',
    'تبدیلیاں اسی ڈیوائس پر محفوظ ہیں، آن لائن ہوتے ہی ہم آہنگ ہو جائیں گی۔',
  ),
  'Sync needs attention': (
    'Sync par tawajjo chahiye',
    'ہم آہنگی پر توجہ چاہیے',
  ),
  'Your data is safe on this device.': (
    'Data isi device par mehfooz hai.',
    'ڈیٹا اسی ڈیوائس پر محفوظ ہے۔',
  ),
  'today {time}': ('aaj {time}', 'آج {time}'),
  '{kind} · deleted {date}': (
    '{kind} · {date} ko delete hua',
    '{kind} · {date} کو حذف ہوا',
  ),
  'transaction': ('transaction', 'لین دین'),
  'khataEntry': ('khata entry', 'کھاتہ اندراج'),
  'khataPerson': ('khata banda', 'کھاتہ بندہ'),
  'budget': ('budget', 'بجٹ'),
  'goal': ('goal', 'ہدف'),
  'bill': ('bill', 'بل'),
  'committee': ('committee', 'کمیٹی'),
  'The server did not confirm deletion, so nothing was deleted. Please try again.':
      (
        'Server ne delete confirm nahi kiya, is liye kuch delete nahi hua. Dobara try karein.',
        'سرور نے حذف تصدیق نہیں کیا، اس لیے کچھ حذف نہیں ہوا۔ دوبارہ کوشش کریں۔',
      ),
  'Could not reach the server, so nothing was deleted. Check your connection and try again.':
      (
        'Server tak nahi pohanch sakay, is liye kuch delete nahi hua. Connection check karke dobara try karein.',
        'سرور تک نہیں پہنچ سکے، اس لیے کچھ حذف نہیں ہوا۔ کنکشن دیکھ کر دوبارہ کوشش کریں۔',
      ),
  'Account deletion is not set up on the server yet: deploy the delete-account Edge Function (docs/PHASE_10_SETUP.md), then try again. Nothing was deleted.':
      (
        'Server par account delete abhi set nahi hai: delete-account Edge Function deploy karein (docs/PHASE_10_SETUP.md), phir dobara try karein. Kuch delete nahi hua.',
        'سرور پر اکاؤنٹ حذف ابھی مقرر نہیں ہے: delete-account Edge Function تعینات کریں (docs/PHASE_10_SETUP.md)، پھر دوبارہ کوشش کریں۔ کچھ حذف نہیں ہوا۔',
      ),
  'Your session has expired. Sign in again, then delete the account. Nothing was deleted.':
      (
        'Session expire ho gaya hai. Dobara sign in karein, phir account delete karein. Kuch delete nahi hua.',
        'سیشن ختم ہو گیا ہے۔ دوبارہ سائن ان کریں، پھر اکاؤنٹ حذف کریں۔ کچھ حذف نہیں ہوا۔',
      ),
  '{message} Nothing was deleted.': (
    '{message} Kuch delete nahi hua.',
    '{message} کچھ حذف نہیں ہوا۔',
  ),
  'Account deletion failed on the server (error {status}). Nothing was deleted — please try again.':
      (
        'Server par account delete fail ho gaya (error {status}). Kuch delete nahi hua — dobara try karein.',
        'سرور پر اکاؤنٹ حذف ناکام ہو گیا (خرابی {status})۔ کچھ حذف نہیں ہوا — دوبارہ کوشش کریں۔',
      ),
  'Account deletion is not connected in this build (no backend configuration). Nothing was deleted.':
      (
        'Is build mein account delete connected nahi hai (backend configuration nahi). Kuch delete nahi hua.',
        'اس بلڈ میں اکاؤنٹ حذف منسلک نہیں ہے (بیک اینڈ ترتیب نہیں)۔ کچھ حذف نہیں ہوا۔',
      ),
  'This deletes your account ({email}) and ALL synced data from the server — transactions, budgets, goals, bills and Udhar Khata — and clears this account\'s data from this device. This cannot be undone.\n\nTip: export your data first from Profile → Export my data. Guest data on this device is not touched.':
      (
        'Ye aapka account ({email}) aur server se SAARA synced data — transactions, budget, goal, bill aur Udhar Khata — delete karke is account ka data device se bhi saaf kar dega. Ye wapas nahi ho sakta.\n\nMashwara: pehle Profile → Mera data export karein se data export kar lein. Is device ka guest data nahi chheda jayega.',
        'یہ آپ کا اکاؤنٹ ({email}) اور سرور سے سارا ہم آہنگ ڈیٹا — لین دین، بجٹ، اہداف، بل اور ادھار کھاتہ — حذف کر کے اس اکاؤنٹ کا ڈیٹا ڈیوائس سے بھی صاف کر دے گا۔ یہ واپس نہیں ہو سکتا۔\n\nمشورہ: پہلے پروفائل → میرا ڈیٹا برآمد کریں سے ڈیٹا برآمد کر لیں۔ اس ڈیوائس کا مہمان ڈیٹا نہیں چھیڑا جائے گا۔',
      ),
  'Of course friend, let us calculate zakat 🤲\nFrom the app I found: cash {cash}, to receive in the ledger {receivables}, to pay {debts} (debt will be subtracted).\nI will fetch today\'s gold/silver rate myself, you never need to tell me the rate. First tell me: how much gold do you have? Write in grams or tola, for example "2 tola 22 karat" or "10 gram". If you have no gold, write "none".':
      (
        'Zaroor dost, zakat ka hisaab karte hain 🤲\nApp se mujhe ye mil gaya hai: cash hisaab {cash}, khata mein lene hain {receivables}, dene hain {debts} (qarz minus hoga).\nAaj ka sona/chandi rate main khud le aaunga, aap ko rate batane ki zaroorat nahi. Pehle ye bata dein: aap ke paas sona kitna hai? Gram ya tola mein likh dein, maslan "2 tola 22 karat" ya "10 gram". Sona nahi hai to "nahi hai" likh dein.',
        'ضرور دوست، زکوٰۃ کا حساب کرتے ہیں 🤲\nایپ سے مجھے یہ مل گیا ہے: نقد حساب {cash}، کھاتے میں لینے ہیں {receivables}، دینے ہیں {debts} (قرض منہا ہوگا)۔\nآج کا سونا/چاندی ریٹ میں خود لے آؤں گا، آپ کو ریٹ بتانے کی ضرورت نہیں۔ پہلے یہ بتا دیں: آپ کے پاس سونا کتنا ہے؟ گرام یا تولہ میں لکھ دیں، مثلاً "2 tola 22 karat" یا "10 gram"۔ سونا نہیں ہے تو "nahi hai" لکھ دیں۔',
      ),
  'I will try to fetch the rate myself (international rate in PKR, with source and date). Pakistan\'s sarafa rate (announced daily by APGJSA) can be a little higher — if you have today\'s sarafa rate, write it and I will use that. 1 tola = 11.6638 grams.':
      (
        'Rate main khud fetch karne ki koshish karunga (international rate PKR mein, source aur date ke saath bataunga). Pakistan ka sarafa rate (APGJSA roz announce karti hai) thora zyada ho sakta hai — agar aap ke paas aaj ka sarafa rate hai to wo likh dein, wahi use hoga. 1 tola = 11.6638 gram.',
        'ریٹ میں خود لانے کی کوشش کروں گا (بین الاقوامی ریٹ PKR میں، ماخذ اور تاریخ کے ساتھ بتاؤں گا)۔ پاکستان کا صرافہ ریٹ (APGJSA روز اعلان کرتی ہے) تھوڑا زیادہ ہو سکتا ہے — اگر آپ کے پاس آج کا صرافہ ریٹ ہے تو وہ لکھ دیں، وہی استعمال ہوگا۔ 1 تولہ = 11.6638 گرام۔',
      ),
  'I fetched today\'s rate friend ✨ ({date}, source: {source}{cached})\n• Gold 24K: {gold24Tola} per tola ({gold24Gram} per gram)\n• Gold 22K: {gold22Tola} per tola ({gold22Gram} per gram)\n• Silver: {silverTola} per tola ({silverGram} per gram)\nNote: this is the international rate in PKR; the Pakistan sarafa (APGJSA) rate is a little higher. For zakat write "how much zakat is due" and I will calculate with this rate — if you have the sarafa rate you can give that too.':
      (
        'Aaj ka rate le aaya dost ✨ ({date}, source: {source}{cached})\n• Sona 24K: {gold24Tola} per tola ({gold24Gram} per gram)\n• Sona 22K: {gold22Tola} per tola ({gold22Gram} per gram)\n• Chandi: {silverTola} per tola ({silverGram} per gram)\nNote: ye international rate PKR mein hai; Pakistan sarafa (APGJSA) rate thora sa zyada hota hai. Zakat ke liye "zakat kitni banti hai" likh dein, main isi rate se hisaab kar dunga — sarafa rate ho to wo bhi de sakte hain.',
        'آج کا ریٹ لے آیا دوست ✨ ({date}، ماخذ: {source}{cached})\n• سونا 24K: {gold24Tola} فی تولہ ({gold24Gram} فی گرام)\n• سونا 22K: {gold22Tola} فی تولہ ({gold22Gram} فی گرام)\n• چاندی: {silverTola} فی تولہ ({silverGram} فی گرام)\nنوٹ: یہ بین الاقوامی ریٹ PKR میں ہے؛ پاکستان صرافہ (APGJSA) ریٹ تھوڑا سا زیادہ ہوتا ہے۔ زکوٰۃ کے لیے "zakat kitni banti hai" لکھ دیں، میں اسی ریٹ سے حساب کر دوں گا — صرافہ ریٹ ہو تو وہ بھی دے سکتے ہیں۔',
      ),
  ', this is cached — no fresh rate found online': (
    ', ye cached hai — internet par fresh nahi mila',
    '، یہ محفوظ شدہ ہے — انٹرنیٹ پر تازہ نہیں ملا',
  ),
  'Okay friend, I stopped the zakat calculation here. Whenever you like, write "how much zakat is due" to start again.':
      (
        'Theek hai dost, zakat hisaab yahin rok diya. Jab chahein "zakat kitni banti hai" likh kar dobara shuru kar lein.',
        'ٹھیک ہے دوست، زکوٰۃ حساب یہیں روک دیا۔ جب چاہیں "zakat kitni banti hai" لکھ کر دوبارہ شروع کر لیں۔',
      ),
  'I did not understand friend — how much gold is there? Write in grams or tola, for example "2 tola" or "10 gram". If none, write "none".':
      (
        'Samajh nahi aaya dost — sona kitna hai, gram ya tola mein likh dein, maslan "2 tola" ya "10 gram". Nahi hai to "nahi hai" likh dein.',
        'سمجھ نہیں آیا دوست — سونا کتنا ہے، گرام یا تولہ میں لکھ دیں، مثلاً "2 tola" یا "10 gram"۔ نہیں ہے تو "nahi hai" لکھ دیں۔',
      ),
  'Okay, no gold. And how much silver is there? Tell me in grams or tola, or write "none".':
      (
        'Theek hai, sona nahi hai. Aur chandi kitni hai? Gram ya tola mein bata dein, nahi hai to "nahi hai" likh dein.',
        'ٹھیک ہے، سونا نہیں ہے۔ اور چاندی کتنی ہے؟ گرام یا تولہ میں بتا دیں، نہیں ہے تو "nahi hai" لکھ دیں۔',
      ),
  'Noted: gold {grams} grams ({karat} karat). And how much silver is there? Tell me in grams or tola, or write "none".':
      (
        'Note kar liya: sona {grams} gram ({karat} karat). Aur chandi kitni hai? Gram ya tola mein bata dein, nahi hai to "nahi hai".',
        'نوٹ کر لیا: سونا {grams} گرام ({karat} قیراط)۔ اور چاندی کتنی ہے؟ گرام یا تولہ میں بتا دیں، نہیں ہے تو "nahi hai"۔',
      ),
  'How much silver is there friend? Write in grams or tola, for example "5 tola". If none, write "none".':
      (
        'Chandi kitni hai dost? Gram ya tola mein likh dein, maslan "5 tola". Nahi hai to "nahi hai".',
        'چاندی کتنی ہے دوست؟ گرام یا تولہ میں لکھ دیں، مثلاً "5 tola"۔ نہیں ہے تو "nahi hai"۔',
      ),
  'Now tell me today\'s gold rate — how much is 24 karat per tola? {help}': (
    'Ab aaj ka sona rate bata dein — 24 karat per tola kitna hai? {help}',
    'اب آج کا سونا ریٹ بتا دیں — 24 قیراط فی تولہ کتنا ہے؟ {help}',
  ),
  'Now tell me today\'s silver rate — how much per tola? {help}': (
    'Ab aaj ka chandi rate bata dein — per tola kitna hai? {help}',
    'اب آج کا چاندی ریٹ بتا دیں — فی تولہ کتنا ہے؟ {help}',
  ),
  'I did not understand that rate friend. Write 24 karat gold per tola in rupees, for example "382536" or "3 lakh 82 hazar".':
      (
        'Ye rate samajh nahi aaya dost. 24 karat sona per tola rupees mein likh dein, maslan "382536" ya "3 lakh 82 hazar".',
        'یہ ریٹ سمجھ نہیں آیا دوست۔ 24 قیراط سونا فی تولہ روپے میں لکھ دیں، مثلاً "382536" یا "3 lakh 82 hazar"۔',
      ),
  'Thank you. Now tell me today\'s silver rate per tola (nisab is on silver), for example "4652".':
      (
        'Shukriya. Ab chandi ka aaj ka rate per tola bata dein (nisab chandi par rakha hai), maslan "4652".',
        'شکریہ۔ اب چاندی کا آج کا ریٹ فی تولہ بتا دیں (نصاب چاندی پر رکھا ہے)، مثلاً "4652"۔',
      ),
  'I did not understand the silver rate friend. Write per tola in rupees, for example "4652".':
      (
        'Chandi rate samajh nahi aaya dost. Per tola rupees mein likh dein, maslan "4652".',
        'چاندی ریٹ سمجھ نہیں آیا دوست۔ فی تولہ روپے میں لکھ دیں، مثلاً "4652"۔',
      ),
  'gold rate {rate}/tola': ('sona rate {rate}/tola', 'سونا ریٹ {rate}/تولہ'),
  'silver rate {rate}/tola': (
    'chandi rate {rate}/tola',
    'چاندی ریٹ {rate}/تولہ',
  ),
  ' ({grams}g, {karat} karat)': (
    ' ({grams}g, {karat} karat)',
    ' ({grams}g، {karat} قیراط)',
  ),
  'I fetched the rate myself ({rates}, {date}, source: {source}). If the sarafa rate differs, tell me and I will recalculate.':
      (
        'Rate main ne khud liya tha ({rates}, {date}, source: {source}). Sarafa rate mukhtalif ho to bata dein, dobara hisaab kar dunga.',
        'ریٹ میں نے خود لیا تھا ({rates}، {date}، ماخذ: {source})۔ صرافہ ریٹ مختلف ہو تو بتا دیں، دوبارہ حساب کر دوں گا۔',
      ),
  'You gave the rate ({rates}, {date}).': (
    'Rate aap ne diya tha ({rates}, {date}).',
    'ریٹ آپ نے دیا تھا ({rates}، {date})۔',
  ),
  'Calculation done friend 🤲\n• Cash: {cash}\n• Gold: {gold}{goldDetail}\n• Silver: {silver}\n• To receive: {receivables} · To pay (subtracted): {debts}\n• Zakatable wealth: {net}\n• Nisab (silver 612.36g): {nisab}\n{zakatLine}\n{rateLine} I saved this calculation — history is in menu (☰) → Zakat calculator.\nNote: this is a calculator, not a fatwa. Zakat is obligatory when wealth stays at nisab for a full lunar year (haul); please confirm with a scholar of your school.':
      (
        'Hisaab ho gaya dost 🤲\n• Cash hisaab: {cash}\n• Sona: {gold}{goldDetail}\n• Chandi: {silver}\n• Lene hain: {receivables} · Dene hain (minus): {debts}\n• Zakatable maal: {net}\n• Nisab (chandi 612.36g): {nisab}\n{zakatLine}\n{rateLine} Ye hisaab save kar diya hai — menu (☰) → Zakat calculator mein history mil jayegi.\nNote: ye calculator hai, fatwa nahi. Zakat tab wajib hoti hai jab maal nisab par poora lunar saal (haul) rahe; apne maslak ke aalim se confirm kar lein.',
        'حساب ہو گیا دوست 🤲\n• نقد حساب: {cash}\n• سونا: {gold}{goldDetail}\n• چاندی: {silver}\n• لینے ہیں: {receivables} · دینے ہیں (منہا): {debts}\n• قابل زکوٰۃ مال: {net}\n• نصاب (چاندی 612.36g): {nisab}\n{zakatLine}\n{rateLine} یہ حساب محفوظ کر دیا ہے — مینو (☰) → زکوٰۃ کیلکولیٹر میں تاریخ مل جائے گی۔\nنوٹ: یہ کیلکولیٹر ہے، فتویٰ نہیں۔ زکوٰۃ تب واجب ہوتی ہے جب مال نصاب پر پورا قمری سال (حول) رہے؛ اپنے مسلک کے عالم سے تصدیق کر لیں۔',
      ),
  '• Zakat (2.5%): {amount}': (
    '• Zakat (2.5%): {amount}',
    '• زکوٰۃ (2.5%): {amount}',
  ),
  '• Below nisab, no zakat is due on this calculation.': (
    '• Nisab se kam hai, is hisaab par zakat nahi banti.',
    '• نصاب سے کم ہے، اس حساب پر زکوٰۃ نہیں بنتی۔',
  ),
  'How much did I spend on food this month?': (
    'Is mahine khana par kitna kharcha hua?',
    'اس مہینے کھانے پر کتنا خرچ ہوا؟',
  ),
  'How much can I safely spend?': (
    'Main kitna mehfooz tareeqe se kharch kar sakta hun?',
    'میں کتنا محفوظ طریقے سے خرچ کر سکتا ہوں؟',
  ),
  'Which bills are coming up?': (
    'Kaun se bill aanay walay hain?',
    'کون سے بل آنے والے ہیں؟',
  ),
  'Chat': ('Chat', 'چیٹ'),
  'Zakat is calculated in the Zakat calculator in the menu (☰), friend — the app fetches today\'s gold/silver rate itself, I never invent a live rate. Right now your cash is {total}, to receive in the ledger {receivables} and to pay {debts} (debt is subtracted from zakatable wealth). These are prefilled in the calculator. This is only a calculator, not a fatwa — please confirm with a scholar.':
      (
        'Zakat ka hisaab menu (☰) ke Zakat calculator mein hota hai, dost — aaj ka sona/chandi rate app khud le aata hai, main live rate invent nahi karta. Abhi cash {total} hai, khata mein lene hain {receivables} aur dene hain {debts} (qarz zakatable maal se minus hota hai). Calculator mein ye prefill ho jayenge. Ye sirf calculator hai, fatwa nahi — tasdeeq ke liye kisi aalim se zaroor poochh lein.',
        'زکوٰۃ کا حساب مینو (☰) کے زکوٰۃ کیلکولیٹر میں ہوتا ہے، دوست — آج کا سونا/چاندی ریٹ ایپ خود لے آتی ہے، میں لائیو ریٹ نہیں بناتا۔ ابھی نقد {total} ہے، کھاتے میں لینے ہیں {receivables} اور دینے ہیں {debts} (قرض قابل زکوٰۃ مال سے منہا ہوتا ہے)۔ کیلکولیٹر میں یہ پہلے سے بھر جائے گا۔ یہ صرف کیلکولیٹر ہے، فتویٰ نہیں — تصدیق کے لیے کسی عالم سے ضرور پوچھ لیں۔',
      ),
  'By your last saved zakat calculation, zakatable wealth was {net}, nisab {nisab} ({basis} basis), and zakat was {zakat}. Right now cash is {total}, to receive {receivables}, to pay {debts} — for a fresh calculation write here "how much zakat is due", I will ask gold/silver and calculate. This is only a calculator, not a fatwa — please confirm with a scholar.':
      (
        'Aapki aakhri saved zakat calculation ke mutabiq zakatable maal {net} tha, nisab {nisab} ({basis} basis), aur zakat {zakat} banti thi. Abhi cash {total} hai, lene {receivables}, dene {debts} hain — taaza hisaab ke liye yahin likhein "zakat kitni banti hai", main sona/chandi poochh kar hisaab kar dunga. Ye sirf calculator hai, fatwa nahi — tasdeeq ke liye kisi aalim se poochh lein.',
        'آپ کے آخری محفوظ زکوٰۃ حساب کے مطابق قابل زکوٰۃ مال {net} تھا، نصاب {nisab} ({basis} بنیاد)، اور زکوٰۃ {zakat} بنتی تھی۔ ابھی نقد {total} ہے، لینے {receivables}، دینے {debts} ہیں — تازہ حساب کے لیے یہیں لکھیں "zakat kitni banti hai"، میں سونا/چاندی پوچھ کر حساب کر دوں گا۔ یہ صرف کیلکولیٹر ہے، فتویٰ نہیں — تصدیق کے لیے کسی عالم سے پوچھ لیں۔',
      ),
  'There is no committee record yet, friend. Create one from the menu (☰), or write: "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai".':
      (
        'Abhi koi committee record nahi hai, dost. Menu (☰) se bana lein, ya likhein: "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai".',
        'ابھی کوئی کمیٹی ریکارڈ نہیں ہے، دوست۔ مینو (☰) سے بنا لیں، یا لکھیں: "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai"۔',
      ),
  '{name}: {members} members, {instalment} every month, pot {pot}, my turn month {turn} ({date}), {paid}/{members} instalments paid.':
      (
        '{name}: {members} banday, har mahine {instalment}, pot {pot}, meri bari month {turn} ({date}), {paid}/{members} qistein di hui.',
        '{name}: {members} بندے، ہر مہینے {instalment}، پوٹ {pot}، میری باری مہینہ {turn} ({date})، {paid}/{members} قسطیں دی ہوئی۔',
      ),
  'You have to pay {name} {amount}.': (
    '{name} ko {amount} dene hain.',
    '{name} کو {amount} دینے ہیں۔',
  ),
  'You have to receive {amount} from {name}.': (
    '{name} se {amount} lene hain.',
    '{name} سے {amount} لینے ہیں۔',
  ),
  'You are settled up with {name} — nothing to pay or receive.': (
    '{name} ke saath hisaab barabar hai — kuch dena lena nahi.',
    '{name} کے ساتھ حساب برابر ہے — کچھ دینا لینا نہیں۔',
  ),
  'Udhar Khata: {pay} to pay in total and {receive} to receive.': (
    'Udhar Khata: kul {pay} dene hain aur {receive} lene hain.',
    'ادھار کھاتہ: کل {pay} دینے ہیں اور {receive} لینے ہیں۔',
  ),
  'I do not have any recorded transactions yet, so I cannot answer from your data. Add your first income or expense, then I will answer from your own numbers, promise! I never invent figures.':
      (
        'Abhi mere paas aapki koi recorded transaction nahi hai, is liye data se jawab nahi de sakta. Pehli income ya kharcha add karein, phir main aapke apne numbers se jawab dunga, wada! Main kabhi figures invent nahi karta.',
        'ابھی میرے پاس آپ کا کوئی درج لین دین نہیں ہے، اس لیے ڈیٹا سے جواب نہیں دے سکتا۔ پہلی آمدنی یا خرچ شامل کریں، پھر میں آپ کے اپنے اعداد سے جواب دوں گا، وعدہ! میں کبھی اعداد نہیں بناتا۔',
      ),
  'No data recorded yet': (
    'Abhi koi data record nahi',
    'ابھی کوئی ڈیٹا درج نہیں',
  ),
  'You spent {amount} on {category} {period} (net of refunds).': (
    'Aap ne {period} {category} par {amount} kharch kiye (refund minus karke).',
    'آپ نے {period} {category} پر {amount} خرچ کیے (رقم واپسی منہا کر کے)۔',
  ),
  'No spending recorded this month yet.': (
    'Is mahine abhi koi kharcha record nahi hai.',
    'اس مہینے ابھی کوئی خرچ درج نہیں ہے۔',
  ),
  '{category} is where most of your money went this month: {amount}, about {share}% of net spending.':
      (
        'Is mahine sab se zyada paisa {category} par gaya: {amount}, kul kharche ka taqreeban {share}%.',
        'اس مہینے سب سے زیادہ پیسہ {category} پر گیا: {amount}، کل خرچ کا تقریباً {share}%۔',
      ),
  ' Savings rate: {pct}% of income.': (
    ' Bachat rate: income ka {pct}%.',
    ' بچت شرح: آمدنی کا {pct}%۔',
  ),
  '{period} you earned {income} and spent {spent} (net of refunds), a difference of {net}.':
      (
        '{period} aap ne {income} kamaye aur {spent} kharch kiye (refund minus karke), farq {net} raha.',
        '{period} آپ نے {income} کمائے اور {spent} خرچ کیے (رقم واپسی منہا کر کے)، فرق {net} رہا۔',
      ),
  'Income · {amount}': ('Income · {amount}', 'آمدنی · {amount}'),
  'Spending (expenses − refunds) · {amount}': (
    'Kharcha (kharch − refund) · {amount}',
    'خرچ (اخراجات − رقم واپسی) · {amount}',
  ),
  'Difference · {amount}': ('Farq · {amount}', 'فرق · {amount}'),
  'No confirmed bills are due in the next 30 days. Add recurring bills in Plan and I will track them here.':
      (
        'Aglay 30 din mein koi pakka bill due nahi hai. Plan mein har dafa ke bill add karein, main yahan track karunga.',
        'اگلے 30 دن میں کوئی پکا بل واجب نہیں ہے۔ منصوبے میں باقاعدہ بل شامل کریں، میں یہاں دیکھوں گا۔',
      ),
  'Next 30 days': ('Aglay 30 din', 'اگلے 30 دن'),
  '{count} confirmed bill(s) totalling {total} are due in the next 30 days.': (
    'Aglay 30 din mein kul {total} ke {count} pakke bill due hain.',
    'اگلے 30 دن میں کل {total} کے {count} پکے بل واجب ہیں۔',
  ),
  '{name} · {amount} · due {date}': (
    '{name} · {amount} · due {date}',
    '{name} · {amount} · واجب {date}',
  ),
  'You can safely spend about {amount} right now, after confirmed bills, goal pace, and your buffer.':
      (
        'Pakke bill, goal pace aur buffer ke baad abhi taqreeban {amount} mehfooz tareeqe se kharch kar sakte hain.',
        'پکے بل، ہدف رفتار اور بفر کے بعد ابھی تقریباً {amount} محفوظ طریقے سے خرچ کر سکتے ہیں۔',
      ),
  'Today, bills due in next 30 days': (
    'Aaj, aglay 30 din mein due bill',
    'آج، اگلے 30 دن میں واجب بل',
  ),
  'Total balance · {amount}': ('Kul balance · {amount}', 'کل بیلنس · {amount}'),
  'Upcoming confirmed bills ({count}) · −{amount}': (
    'Aanay walay pakke bill ({count}) · −{amount}',
    'آنے والے پکے بل ({count}) · −{amount}',
  ),
  'Savings goal pace · −{amount}': (
    'Bachat goal pace · −{amount}',
    'بچت ہدف رفتار · −{amount}',
  ),
  'Safety buffer · −{amount}': (
    'Safety buffer · −{amount}',
    'حفاظتی بفر · −{amount}',
  ),
  'Available to spend · {amount}': (
    'Kharch ke liye available · {amount}',
    'خرچ کے لیے دستیاب · {amount}',
  ),
  'You have no budgets yet. Create one in Plan and I will report progress against it here.':
      (
        'Abhi koi budget nahi hai. Plan mein banayein, main yahan progress bataunga.',
        'ابھی کوئی بجٹ نہیں ہے۔ منصوبے میں بنائیں، میں یہاں پیش رفت بتاؤں گا۔',
      ),
  '{title} · {spent} of {limit}': (
    '{title} · {limit} mein se {spent}',
    '{title} · {limit} میں سے {spent}',
  ),
  'All budgets are within their limits this month.': (
    'Saare budget is mahine apni limit ke andar hain.',
    'سارے بجٹ اس مہینے اپنی حد کے اندر ہیں۔',
  ),
  '{count} budget(s) are over their limit this month.': (
    'Is mahine {count} budget limit se upar hain.',
    'اس مہینے {count} بجٹ حد سے اوپر ہیں۔',
  ),
  'You have no savings goals yet. Add one in Plan with a target amount and date and I will track the pace.':
      (
        'Abhi koi bachat goal nahi hai. Plan mein target raqam aur date ke saath add karein, main pace track karunga.',
        'ابھی کوئی بچت ہدف نہیں ہے۔ منصوبے میں ہدف رقم اور تاریخ کے ساتھ شامل کریں، میں رفتار دیکھوں گا۔',
      ),
  ' · pace {amount}/month': (
    ' · pace {amount}/mahina',
    ' · رفتار {amount}/مہینہ',
  ),
  '{name} · {saved} of {target}': (
    '{name} · {target} mein se {saved}',
    '{name} · {target} میں سے {saved}',
  ),
  'Here is where your savings goals stand.': (
    'Bachat goal ki surat-e-haal ye hai.',
    'بچت اہداف کی صورتحال یہ ہے۔',
  ),
  'Your total balance is {amount}.': (
    'Aapka kul balance {amount} hai.',
    'آپ کا کل بیلنس {amount} ہے۔',
  ),
  'Cash balance · {amount}': (
    'Cash balance · {amount}',
    'نقد بیلنس · {amount}',
  ),
  'Pending transactions are excluded until posted.': (
    'Pending transactions posted hone tak shamil nahi hote.',
    'زیر التوا لین دین درج ہونے تک شامل نہیں ہوتے۔',
  ),
  'This week you earned {income} and spent {spent} (net of refunds).': (
    'Is hafte aap ne {income} kamaye aur {spent} kharch kiye (refund minus karke).',
    'اس ہفتے آپ نے {income} کمائے اور {spent} خرچ کیے (رقم واپسی منہا کر کے)۔',
  ),
  'This week (Mon–Sun)': ('Is hafte (Peer–Itwaar)', 'اس ہفتے (پیر–اتوار)'),
  'Spending · {amount}': ('Kharcha · {amount}', 'خرچ · {amount}'),
  'I can answer about your recorded spending, income, bills, budgets, goals and balance, friend. Try asking something like: "how much did I spend on food this month?" — I never guess figures, I only use your own records.':
      (
        'Main aapke recorded kharche, income, bills, budgets, goals aur balance ke baare mein jawab de sakta hun, dost. Kuch aisa poochh kar dekhein: "is mahine khana par kitna kharcha hua?" — main figures kabhi guess nahi karta, sirf aapke apne records use karta hun.',
        'میں آپ کے درج خرچ، آمدنی، بلوں، بجٹ، اہداف اور بیلنس کے بارے میں جواب دے سکتا ہوں، دوست۔ کچھ ایسا پوچھ کر دیکھیں: "is mahine khana par kitna kharcha hua?" — میں اعداد کبھی اندازے سے نہیں بتاتا، صرف آپ کے اپنے ریکارڈ استعمال کرتا ہوں۔',
      ),
  'Your recorded data': ('Aapka recorded data', 'آپ کا درج ڈیٹا'),
  'Hello friend! 😊': ('Hello dost! 😊', 'ہیلو دوست! 😊'),
  '{hello} How are you? I am here to help you keep track of your money. Add an expense or income, make a goal/budget plan, or ask about your records — just say it!':
      (
        '{hello} Kaisay hain aap? Main aapke paiso ka hisaab rakhne mein madad ke liye hazir hun. Kharcha ya income add karna ho, koi goal/budget plan banana ho, ya apne records ke baare mein poochhna ho — bas bol dein!',
        '{hello} کیسے ہیں آپ؟ میں آپ کے پیسوں کا حساب رکھنے میں مدد کے لیے حاضر ہوں۔ خرچ یا آمدنی شامل کرنا ہو، کوئی ہدف/بجٹ منصوبہ بنانا ہو، یا اپنے ریکارڈ کے بارے میں پوچھنا ہو — بس بول دیں!',
      ),
  'This entry was already added ({amount}) — I did not add it again. If it is a new entry, write it with details.':
      (
        'Ye entry pehle hi add ho chuki hai ({amount}) — dobara add nahi ki. Nayi entry hai to tafseel ke saath likhein.',
        'یہ اندراج پہلے ہی شامل ہو چکا ہے ({amount}) — دوبارہ شامل نہیں کیا۔ نیا اندراج ہے تو تفصیل کے ساتھ لکھیں۔',
      ),
  'This was already added: {amount} credit with {person}. I did not add it again — if it is a new entry, write it with details.':
      (
        'Ye pehle hi add ho chuka hai: {person} se {amount} udhar. Dobara add nahi kiya — nayi entry hai to tafseel ke saath likhein.',
        'یہ پہلے ہی شامل ہو چکا ہے: {person} سے {amount} ادھار۔ دوبارہ شامل نہیں کیا — نیا اندراج ہے تو تفصیل کے ساتھ لکھیں۔',
      ),
  'Friend, the rate could not be fetched just now (please check your internet). I never invent a rate — ask again in a little while, or tell me today\'s rate from your sarafa and I will calculate zakat.':
      (
        'Dost, abhi rate fetch nahi ho saka (internet check kar lein). Main rate invent nahi karta — thori der baad dobara pooch lein, ya apne sarafa ka aaj ka rate bata dein to zakat hisaab kar dun.',
        'دوست، ابھی ریٹ نہیں لایا جا سکا (انٹرنیٹ دیکھ لیں)۔ میں ریٹ نہیں بناتا — تھوڑی دیر بعد دوبارہ پوچھ لیں، یا اپنے صرافہ کا آج کا ریٹ بتا دیں تو زکوٰۃ حساب کر دوں۔',
      ),
  ' (AI unavailable, parsed on-device)': (
    ' (AI available nahi, on-device parse kiya)',
    ' (AI دستیاب نہیں، ڈیوائس پر سمجھا)',
  ),
  ' (parsed on-device)': (' (on-device parse kiya)', ' (ڈیوائس پر سمجھا)'),
  ' (parsed on-device; full AI needs sign-in)': (
    ' (on-device parse kiya; full AI ke liye sign in karein)',
    ' (ڈیوائس پر سمجھا؛ مکمل AI کے لیے سائن ان کریں)',
  ),
  'Great plan! 🎯 How much does {name} cost? Tell me the amount, and by when the target should be — I will make the plan. Nothing added yet.':
      (
        'Bohat khoob plan hai! 🎯 {name} kitne ki leni hai? Amount bata dein, aur kab tak ka target rakhein — main plan bana dunga. Kuch add nahi kiya abhi.',
        'بہت خوب منصوبہ ہے! 🎯 {name} کتنے کی لینی ہے؟ رقم بتا دیں، اور کب تک کا ہدف رکھیں — میں منصوبہ بنا دوں گا۔ کچھ شامل نہیں کیا ابھی۔',
      ),
  'Sure! What monthly budget should I keep for {name}? Tell me the amount and I will set it.':
      (
        'Zaroor! {name} ka budget kitna rakhun mahine ka? Amount bata dein, main set kar dunga.',
        'ضرور! {name} کا بجٹ کتنا رکھوں مہینے کا؟ رقم بتا دیں، میں لگا دوں گا۔',
      ),
  'Okay friend! How much is {name}? Tell me the amount and I will remember it.':
      (
        'Theek hai dost! {name} kitne ka aata hai? Amount bata dein, main yaad rakh lunga.',
        'ٹھیک ہے دوست! {name} کتنے کا آتا ہے؟ رقم بتا دیں، میں یاد رکھ لوں گا۔',
      ),
  ', {amount} already saved': (
    ', {amount} pehle se saved',
    '، {amount} پہلے سے بچایا ہوا',
  ),
  'Great! 🎯 Noted the {name} target {amount}{saved}. By when do you want it? Tell me a date (e.g. "31 dec 2027" or "next year"), or write "no date" and I will create it like that.':
      (
        'Bohat khoob! 🎯 {name} ka target {amount}{saved} note kar liya. Kab tak lena hai? Date bata dein (e.g. "31 dec 2027" ya "agle saal"), ya "bina date ke" likh dein to waisay hi bana dunga.',
        'بہت خوب! 🎯 {name} کا ہدف {amount}{saved} نوٹ کر لیا۔ کب تک لینا ہے؟ تاریخ بتا دیں (جیسے "31 dec 2027" یا "agle saal")، یا "bina date ke" لکھ دیں تو ویسے ہی بنا دوں گا۔',
      ),
  'Okay friend, the plan is cancelled. Whenever you feel like it, just say so — I am here! 😊':
      (
        'Theek hai dost, plan cancel kar diya. Jab dil kare, bas bol dein — main hazir hun! 😊',
        'ٹھیک ہے دوست، منصوبہ منسوخ کر دیا۔ جب دل کرے، بس بول دیں — میں حاضر ہوں! 😊',
      ),
  'Done! 🎯': ('Ho gaya! 🎯', 'ہو گیا! 🎯'),
  'Done! {name} goal created 🎯': (
    'Ho gaya! {name} goal bana diya 🎯',
    'ہو گیا! {name} ہدف بنا دیا 🎯',
  ),
  ' — by {date}': (' — {date} tak', ' — {date} تک'),
  ', save about {amount} every month': (
    ', har mahine takreeban {amount} jama karne honge',
    '، ہر مہینے تقریباً {amount} جمع کرنے ہوں گے',
  ),
  '{name} goal: {target} target, {saved} saved{pace}. You can do it! 💪': (
    '{name} goal: {target} target, {saved} saved{pace}. Aap kar sakte hain! 💪',
    '{name} ہدف: {target} ہدف، {saved} بچایا{pace}۔ آپ کر سکتے ہیں! 💪',
  ),
  'Overall': ('Overall', 'مجموعی'),
  '{category} budget: {amount} every month. I will keep an eye on it, do not worry! 😊':
      (
        '{category} budget: {amount} har mahina. Main nazar rakhunga, fikar na karein! 😊',
        '{category} بجٹ: {amount} ہر مہینہ۔ میں نظر رکھوں گا، فکر نہ کریں! 😊',
      ),
  'Done! Bill remembered 🧾': (
    'Ho gaya! Bill yaad rakh liya 🧾',
    'ہو گیا! بل یاد رکھ لیا 🧾',
  ),
  '{name}: {amount} · {cadence} · next due date {date}. I will remind you on time!':
      (
        '{name}: {amount} · {cadence} · agli due date {date}. Waqt par yaad dila dunga!',
        '{name}: {amount} · {cadence} · اگلی واجب تاریخ {date}۔ وقت پر یاد دلا دوں گا!',
      ),
  'How much did you take from {person}, friend? Write the amount, I am remembering it — nothing added yet. 😊':
      (
        '{person} se kitne liye thay dost? Amount likh dein, main yaad rakh raha hun — kuch add nahi kiya abhi. 😊',
        '{person} سے کتنے لیے تھے دوست؟ رقم لکھ دیں، میں یاد رکھ رہا ہوں — کچھ شامل نہیں کیا ابھی۔ 😊',
      ),
  'Got the amount, thank you! Who was this with, or what was it spent on? Nothing added yet.':
      (
        'Amount mil gaya, shukriya! Ye kis ke saath tha, ya kis cheez par kharcha hua? Kuch add nahi kiya abhi.',
        'رقم مل گئی، شکریہ! یہ کس کے ساتھ تھا، یا کس چیز پر خرچ ہوا؟ کچھ شامل نہیں کیا ابھی۔',
      ),
  'I did not understand, friend — write it with an amount, e.g. "rashid se hazar manga", "aaj 2000 ka khana khaya" or "macbook ke liye plan bnao". Nothing added, do not worry.':
      (
        'Samajh nahi aaya dost — amount ke saath likh dein, e.g. "rashid se hazar manga", "aaj 2000 ka khana khaya" ya "macbook ke liye plan bnao". Kuch add nahi kiya, fikar na karein.',
        'سمجھ نہیں آیا دوست — رقم کے ساتھ لکھ دیں، جیسے "rashid se hazar manga"، "aaj 2000 ka khana khaya" یا "macbook ke liye plan bnao"۔ کچھ شامل نہیں کیا، فکر نہ کریں۔',
      ),
  'I could not find a clear amount. Write it with an amount, e.g. "Ahmed se 5000 udhar liye hain" — nothing added.':
      (
        'Amount clear nahi mila. Amount ke saath likhein, e.g. "Ahmed se 5000 udhar liye hain" — kuch add nahi kiya.',
        'رقم واضح نہیں ملی۔ رقم کے ساتھ لکھیں، جیسے "Ahmed se 5000 udhar liye hain" — کچھ شامل نہیں کیا۔',
      ),
  'When do you have to pay {name}, friend? Tell me the date (e.g. "30 dec") — nothing added yet.':
      (
        '{name} ko kab dene hain dost? Date bata dein (e.g. "30 dec") — abhi kuch add nahi kiya.',
        '{name} کو کب دینے ہیں دوست؟ تاریخ بتا دیں (جیسے "30 dec") — ابھی کچھ شامل نہیں کیا۔',
      ),
  'When do you have to receive from {name}, friend? Tell me the date (e.g. "30 dec") — nothing added yet.':
      (
        '{name} se kab lene hain dost? Date bata dein (e.g. "30 dec") — abhi kuch add nahi kiya.',
        '{name} سے کب لینے ہیں دوست؟ تاریخ بتا دیں (جیسے "30 dec") — ابھی کچھ شامل نہیں کیا۔',
      ),
  ' · due {date} — I will remind you on time!': (
    ' · due {date} — waqt par yaad dila dunga!',
    ' · واجب {date} — وقت پر یاد دلا دوں گا!',
  ),
  '{kind}: {amount} · {name} · now {balance}{due}': (
    '{kind}: {amount} · {name} · ab {balance}{due}',
    '{kind}: {amount} · {name} · اب {balance}{due}',
  ),
  '{type}: {amount} · {category} · {name}': (
    '{type}: {amount} · {category} · {name}',
    '{type}: {amount} · {category} · {name}',
  ),
  'Friend, there is no committee record yet. Create a committee first — from the menu (☰), or write "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai". Nothing added.':
      (
        'Dost, abhi koi committee record nahi hai. Pehle committee bana lein — menu (☰) se, ya likhein "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai". Kuch add nahi kiya.',
        'دوست، ابھی کوئی کمیٹی ریکارڈ نہیں ہے۔ پہلے کمیٹی بنا لیں — مینو (☰) سے، یا لکھیں "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai"۔ کچھ شامل نہیں کیا۔',
      ),
  'All instalments of {name} are paid, friend! 🎉': (
    '{name} ki saari qistein di ja chuki hain, dost! 🎉',
    '{name} کی ساری قسطیں دی جا چکی ہیں، دوست! 🎉',
  ),
  '{name} month {month} instalment: {amount} · {paid}/{members} instalments done. You will get the pot {pot} in month {turn}.':
      (
        '{name} month {month} qist: {amount} · {paid}/{members} qistein ho gayin. Pot {pot} month {turn} mein milega.',
        '{name} مہینہ {month} قسط: {amount} · {paid}/{members} قسطیں ہو گئیں۔ پوٹ {pot} مہینہ {turn} میں ملے گا۔',
      ),
  'I will create the committee, friend! How many members are there and what is the monthly instalment? E.g. "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai". Nothing added yet.':
      (
        'Committee bana deta hun dost! Kitne banday hain aur har mahine kitni qist hai? E.g. "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai". Abhi kuch add nahi kiya.',
        'کمیٹی بنا دیتا ہوں دوست! کتنے بندے ہیں اور ہر مہینے کتنی قسط ہے؟ جیسے "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai"۔ ابھی کچھ شامل نہیں کیا۔',
      ),
  '{members} members · {instalment} every month · pot {pot} · your turn month {turn} ({date}). I will remind you before every instalment!':
      (
        '{members} banday · har mahine {instalment} · pot {pot} · aapki bari month {turn} ({date}). Har qist se pehle yaad dila dunga!',
        '{members} بندے · ہر مہینے {instalment} · پوٹ {pot} · آپ کی باری مہینہ {turn} ({date})۔ ہر قسط سے پہلے یاد دلا دوں گا!',
      ),
  'You do not need to tell me the rate, friend, I will fetch today\'s rate myself… ✨':
      (
        'Rate aap ko batane ki zaroorat nahi dost, aaj ka rate main khud le kar aata hun… ✨',
        'ریٹ آپ کو بتانے کی ضرورت نہیں دوست، آج کا ریٹ میں خود لے کر آتا ہوں… ✨',
      ),
  'Friend, the rate could not be fetched from the internet just now and I never invent a rate. {reply}':
      (
        'Dost, abhi internet se rate nahi mil saka aur main rate invent nahi karta. {reply}',
        'دوست، ابھی انٹرنیٹ سے ریٹ نہیں مل سکا اور میں ریٹ نہیں بناتا۔ {reply}',
      ),
  'Zakat calculation saved: {amount} zakat': (
    'Zakat hisaab save ho gaya: {amount} zakat',
    'زکوٰۃ حساب محفوظ ہو گیا: {amount} زکوٰۃ',
  ),
  'AI · not a financial adviser': (
    'AI · financial adviser nahi hai',
    'AI · مالی مشیر نہیں ہے',
  ),
  'On-device · not a financial adviser': (
    'On-device · financial adviser nahi hai',
    'ڈیوائس پر · مالی مشیر نہیں ہے',
  ),
  '{line} (undone)': ('{line} (wapas le liya)', '{line} (واپس لے لیا)'),
  'Voice input is unavailable or microphone permission was denied. Type instead — typing always works.':
      (
        'Voice input available nahi hai ya microphone ki ijazat nahi mili. Likh kar bhejein — typing hamesha chalti hai.',
        'آواز سے لکھنا دستیاب نہیں ہے یا مائیکروفون کی اجازت نہیں ملی۔ لکھ کر بھیجیں — ٹائپنگ ہمیشہ چلتی ہے۔',
      ),
  'Stop': ('Rokein', 'روکیں'),
  'Speak': ('Bolein', 'بولیں'),
  'I borrowed 5000 from Ahmed today': (
    'Ahmed se 5000 udhar liye hain aaj',
    'آج احمد سے 5000 ادھار لیے ہیں',
  ),
  'Make a plan for a MacBook': (
    'MacBook ke liye plan bnao',
    'MacBook کے لیے منصوبہ بناؤ',
  ),
  '{text}\n({label} · on-device answer; sign in for full AI)': (
    '{text}\n({label} · on-device jawab; full AI ke liye sign in karein)',
    '{text}\n({label} · ڈیوائس پر جواب؛ مکمل AI کے لیے سائن ان کریں)',
  ),
  '{error}\n\nOn-device answer: {text}': (
    '{error}\n\nOn-device jawab: {text}',
    '{error}\n\nڈیوائس پر جواب: {text}',
  ),
  'friend': ('dost', 'دوست'),
  '{salam}, {name} 👋': ('{salam}, {name} 👋', '{salam}، {name} 👋'),
  'Good morning': ('Subah bakhair', 'صبح بخیر'),
  'Good evening': ('Shaam bakhair', 'شام بخیر'),
  'Assalamualaikum': ('Assalamualaikum', 'السلام علیکم'),
  'Make your first entry today and your records come alive': (
    'Aaj pehli entry karein aur hisaab zinda ho jayega',
    'آج پہلا اندراج کریں اور حساب زندہ ہو جائے گا',
  ),
  'Updated your records 1 day this week — a good start': (
    'Is hafte 1 din hisaab update kiya — achi shuruaat hai',
    'اس ہفتے 1 دن حساب تازہ کیا — اچھی شروعات ہے',
  ),
  'Updated your records {days} days this week — great consistency 🔥': (
    'Is hafte {days} din hisaab update kiya — zabardast consistency 🔥',
    'اس ہفتے {days} دن حساب تازہ کیا — زبردست تسلسل 🔥',
  ),
  'Updated your records {days} days this week': (
    'Is hafte {days} din hisaab update kiya',
    'اس ہفتے {days} دن حساب تازہ کیا',
  ),
  'Someone': ('Kisi', 'کسی'),
  'Today is the day to pay {name} {amount}, friend 💸': (
    'Aaj {name} ko {amount} dene ka din hai dost 💸',
    'آج {name} کو {amount} دینے کا دن ہے دوست 💸',
  ),
  'Today is the day to receive {amount} from {name}, friend': (
    'Aaj {name} se {amount} lene ka din hai dost',
    'آج {name} سے {amount} لینے کا دن ہے دوست',
  ),
  'Confirm in Menu (☰) → Udhar Khata and your records update themselves.': (
    'Menu (☰) → Udhar Khata mein confirm karein, hisaab khud update ho jayega.',
    'مینو (☰) → ادھار کھاتہ میں تصدیق کریں، حساب خود تازہ ہو جائے گا۔',
  ),
  'This month is your committee turn 🎉': (
    'Is mahine aapki committee ki bari hai 🎉',
    'اس مہینے آپ کی کمیٹی کی باری ہے 🎉',
  ),
  '{name} instalment {amount}': ('{name} qist {amount}', '{name} قسط {amount}'),
  'Month {month} instalment is due — tell the AI "committee ki qist de di" and I will note it.':
      (
        'Month {month} ki qist due hai — AI ko "committee ki qist de di" bol dein, main note kar dunga.',
        'مہینہ {month} کی قسط واجب ہے — AI کو "committee ki qist de di" بول دیں، میں نوٹ کر دوں گا۔',
      ),
  'Start today\'s records, friend': (
    'Aaj ka hisaab shuru karein dost',
    'آج کا حساب شروع کریں دوست',
  ),
  '{title}: {spent} / {limit} this month — over the limit.': (
    '{title}: {spent} / {limit} is month — limit se zyada.',
    '{title}: {spent} / {limit} اس مہینے — حد سے زیادہ۔',
  ),
  '{title}: {spent} / {limit} this month.': (
    '{title}: {spent} / {limit} is month.',
    '{title}: {spent} / {limit} اس مہینے۔',
  ),
  '{name}: {saved} / {target} saved.': (
    '{name}: {saved} / {target} save ho gaye.',
    '{name}: {saved} / {target} بچا لیے۔',
  ),
  'Reminders': ('Reminders', 'یاد دہانیاں'),
  'Bill, ledger, budget and goal reminders': (
    'Bill, udhar khata, budget aur goal reminders',
    'بل، ادھار کھاتہ، بجٹ اور ہدف کی یاد دہانیاں',
  ),
  'Mark paid ✅': ('Mark paid ✅', 'ادا شدہ نشان لگائیں ✅'),
  'Remind me tomorrow': ('Kal yaad dilao', 'کل یاد دلاؤ'),
  'Microphone permission was denied. You can type instead, or allow the microphone in system settings.':
      (
        'Microphone ki ijazat nahi mili. Likh kar bhej sakte hain, ya system settings mein microphone allow kar dein.',
        'مائیکروفون کی اجازت نہیں ملی۔ لکھ کر بھیج سکتے ہیں، یا سسٹم ترتیبات میں مائیکروفون کی اجازت دے دیں۔',
      ),
  'Voice input stopped ({error}). You can type instead.': (
    'Voice input ruk gaya ({error}). Likh kar bhej sakte hain.',
    'آواز سے لکھنا رک گیا ({error})۔ لکھ کر بھیج سکتے ہیں۔',
  ),
  'Ledger · Committee · Zakat': (
    'Khata · Committee · Zakat',
    'کھاتہ · کمیٹی · زکوٰۃ',
  ),
  'This AI is not a financial adviser. It only helps you understand your own records.':
      (
        'Ye AI financial adviser nahi hai. Sirf aapke apne records samajhne mein madad karta hai.',
        'یہ AI مالی مشیر نہیں ہے۔ صرف آپ کے اپنے ریکارڈ سمجھنے میں مدد کرتا ہے۔',
      ),
  'When you are signed in, a compact summary of your recorded balances, totals, budgets, goals, bills and recent transactions goes through our server to Google to answer. The AI key lives only on the server, never in the app. Your email, date of birth, passwords and transaction notes are never sent.':
      (
        'Jab aap signed in hon, aapke recorded balances, totals, budgets, goals, bills aur haal ki transactions ka mukhtasir khulasa hamare server se Google ko jawab ke liye jata hai. AI key sirf server par hai, app mein kabhi nahi. Aapka email, paidaish ki tareekh, passwords aur transaction notes kabhi nahi bheje jate.',
        'جب آپ سائن ان ہوں، آپ کے درج بیلنس، مجموعوں، بجٹ، اہداف، بلوں اور حالیہ لین دین کا مختصر خلاصہ ہمارے سرور سے Google کو جواب کے لیے جاتا ہے۔ AI کلید صرف سرور پر ہے، ایپ میں کبھی نہیں۔ آپ کا ای میل، تاریخ پیدائش، پاس ورڈ اور لین دین نوٹ کبھی نہیں بھیجے جاتے۔',
      ),
  'Full AI needs sign-in, friend — sign in from Profile and I will answer with full AI. Meanwhile I am still helping on-device.':
      (
        'Full AI ke liye sign in chahiye dost — Profile se sign in karein, phir full AI se jawab dunga. Tab tak on-device madad kar raha hun.',
        'مکمل AI کے لیے سائن ان چاہیے دوست — پروفائل سے سائن ان کریں، پھر مکمل AI سے جواب دوں گا۔ تب تک ڈیوائس پر مدد کر رہا ہوں۔',
      ),
  'AI is not connected in this build yet. I am still helping on-device meanwhile.':
      (
        'Is build mein AI abhi connected nahi hai. Tab tak on-device madad kar raha hun.',
        'اس بلڈ میں AI ابھی منسلک نہیں ہے۔ تب تک ڈیوائس پر مدد کر رہا ہوں۔',
      ),
  'No internet connection, so AI could not be reached. Your data is safe on this device — try again when online, or add the transaction manually.':
      (
        'Internet nahi hai, is liye AI tak nahi pohncha. Aapka data is device par mehfooz hai — online ho kar dobara try karein, ya transaction khud add kar lein.',
        'انٹرنیٹ نہیں ہے، اس لیے AI تک نہیں پہنچا۔ آپ کا ڈیٹا اس ڈیوائس پر محفوظ ہے — آن لائن ہو کر دوبارہ کوشش کریں، یا لین دین خود شامل کر لیں۔',
      ),
  'AI took too long to respond. Try again, or add the transaction manually.': (
    'AI ne jawab mein bohat der laga di. Dobara try karein, ya transaction khud add kar lein.',
    'AI نے جواب میں بہت دیر لگا دی۔ دوبارہ کوشش کریں، یا لین دین خود شامل کر لیں۔',
  ),
  'The connection to AI failed. Try again when online, or add the transaction manually.':
      (
        'AI se connection nahi bana. Online ho kar dobara try karein, ya transaction khud add kar lein.',
        'AI سے رابطہ نہیں بنا۔ آن لائن ہو کر دوبارہ کوشش کریں، یا لین دین خود شامل کر لیں۔',
      ),
  'AI sent a response the app could not read. Try again.': (
    'AI ne aisa jawab bheja jo app parh nahi saki. Dobara try karein.',
    'AI نے ایسا جواب بھیجا جو ایپ پڑھ نہیں سکی۔ دوبارہ کوشش کریں۔',
  ),
  'AI blocked that request for safety reasons. Try rephrasing it as a question about your records.':
      (
        'AI ne hifazati wajah se ye request rok di. Apne records ke baare mein sawal ki surat mein dobara likhein.',
        'AI نے حفاظتی وجہ سے یہ درخواست روک دی۔ اپنے ریکارڈ کے بارے میں سوال کی صورت میں دوبارہ لکھیں۔',
      ),
  'AI blocked that response for safety reasons. Try rephrasing it as a question about your records.':
      (
        'AI ne hifazati wajah se ye jawab rok diya. Apne records ke baare mein sawal ki surat mein dobara likhein.',
        'AI نے حفاظتی وجہ سے یہ جواب روک دیا۔ اپنے ریکارڈ کے بارے میں سوال کی صورت میں دوبارہ لکھیں۔',
      ),
  'AI returned an empty response. Try again.': (
    'AI ne khaali jawab bheja. Dobara try karein.',
    'AI نے خالی جواب بھیجا۔ دوبارہ کوشش کریں۔',
  ),
  'AI reply was not valid JSON, so nothing was added. Try again or add it manually.':
      (
        'AI ka jawab sahi JSON nahi tha, is liye kuch add nahi kiya. Dobara try karein ya khud add kar lein.',
        'AI کا جواب درست JSON نہیں تھا، اس لیے کچھ شامل نہیں کیا۔ دوبارہ کوشش کریں یا خود شامل کر لیں۔',
      ),
  'AI reply had an unexpected shape, so nothing was added. Try again or add it manually.':
      (
        'AI ke jawab ki shakal expected nahi thi, is liye kuch add nahi kiya. Dobara try karein ya khud add kar lein.',
        'AI کے جواب کی شکل متوقع نہیں تھی، اس لیے کچھ شامل نہیں کیا۔ دوبارہ کوشش کریں یا خود شامل کر لیں۔',
      ),
  'Your sign-in session has expired, friend — sign in again from Profile for full AI. Meanwhile I am still helping on-device.':
      (
        'Aapka sign-in session khatam ho gaya hai dost — full AI ke liye Profile se dobara sign in karein. Tab tak on-device madad kar raha hun.',
        'آپ کا سائن ان سیشن ختم ہو گیا ہے دوست — مکمل AI کے لیے پروفائل سے دوبارہ سائن ان کریں۔ تب تک ڈیوائس پر مدد کر رہا ہوں۔',
      ),
  'Today\'s AI limit for your account is complete, friend. It resets tomorrow — meanwhile I am still helping on-device.':
      (
        'Aaj ki AI limit aapke account ke liye poori ho gayi hai dost. Kal reset ho jayegi — tab tak on-device madad kar raha hun.',
        'آج کی AI حد آپ کے اکاؤنٹ کے لیے پوری ہو گئی ہے دوست۔ کل دوبارہ شروع ہو جائے گی — تب تک ڈیوائس پر مدد کر رہا ہوں۔',
      ),
  'The AI server function is not deployed yet (gemini-proxy). I am still helping on-device meanwhile — see docs/PHASE_17_SETUP.md.':
      (
        'AI server function abhi deploy nahi hua (gemini-proxy). Tab tak on-device madad kar raha hun — docs/PHASE_17_SETUP.md dekhein.',
        'AI سرور فنکشن ابھی تعینات نہیں ہوا (gemini-proxy)۔ تب تک ڈیوائس پر مدد کر رہا ہوں — docs/PHASE_17_SETUP.md دیکھیں۔',
      ),
  'AI free-tier limit reached for now. Wait a little and try again, or add the transaction manually.':
      (
        'AI free-tier limit abhi poori ho gayi hai. Thori der ruk kar dobara try karein, ya transaction khud add kar lein.',
        'AI مفت حد ابھی پوری ہو گئی ہے۔ تھوڑی دیر رک کر دوبارہ کوشش کریں، یا لین دین خود شامل کر لیں۔',
      ),
  'That message was too long or not in a shape AI accepts, so nothing was added. Try a shorter message.':
      (
        'Ye message bohat lamba tha ya AI ki qabool shakal mein nahi tha, is liye kuch add nahi kiya. Chhota message try karein.',
        'یہ پیغام بہت لمبا تھا یا AI کی قبول شکل میں نہیں تھا، اس لیے کچھ شامل نہیں کیا۔ چھوٹا پیغام آزمائیں۔',
      ),
  'AI is not set up on the server yet. I am still helping on-device meanwhile — see docs/PHASE_17_SETUP.md.':
      (
        'AI server par abhi set up nahi hai. Tab tak on-device madad kar raha hun — docs/PHASE_17_SETUP.md dekhein.',
        'AI سرور پر ابھی ترتیب نہیں دیا گیا۔ تب تک ڈیوائس پر مدد کر رہا ہوں — docs/PHASE_17_SETUP.md دیکھیں۔',
      ),
  'AI is having trouble right now ({status}). Try again in a minute, or add the transaction manually.':
      (
        'AI ko abhi masla hai ({status}). Aik minute baad dobara try karein, ya transaction khud add kar lein.',
        'AI کو ابھی مسئلہ ہے ({status})۔ ایک منٹ بعد دوبارہ کوشش کریں، یا لین دین خود شامل کر لیں۔',
      ),
  'AI request failed ({status}). Try again, or add the transaction manually.': (
    'AI request fail ho gayi ({status}). Dobara try karein, ya transaction khud add kar lein.',
    'AI درخواست ناکام ہو گئی ({status})۔ دوبارہ کوشش کریں، یا لین دین خود شامل کر لیں۔',
  ),
  'AI refused this request. Sign in again and try once more.': (
    'AI ne ye request qabool nahi ki. Dobara sign in karke aik baar phir try karein.',
    'AI نے یہ درخواست قبول نہیں کی۔ دوبارہ سائن ان کر کے ایک بار پھر کوشش کریں۔',
  ),
  'The AI model is not available right now. Try again later.': (
    'AI model abhi available nahi hai. Baad mein dobara try karein.',
    'AI ماڈل ابھی دستیاب نہیں ہے۔ بعد میں دوبارہ کوشش کریں۔',
  ),
  'This AI is not a financial adviser, it only helps you. Sending a message adds the entry at once — Undo/Edit is on the card.':
      (
        'Ye AI financial adviser nahi hai, sirf aapki madad ke liye hai. Message bhejte hi entry add ho jati hai — card par Undo/Edit hai.',
        'یہ AI مالی مشیر نہیں ہے، صرف آپ کی مدد کے لیے ہے۔ پیغام بھیجتے ہی اندراج شامل ہو جاتا ہے — کارڈ پر واپس کریں/ترمیم ہے۔',
      ),
  'You are in guest mode, friend — entries still add on-device. Sign in from Profile for full AI.':
      (
        'Aap guest mode mein hain dost — entries on-device add hoti rahen gi. Full AI ke liye Profile se sign in karein.',
        'آپ مہمان موڈ میں ہیں دوست — اندراج ڈیوائس پر شامل ہوتے رہیں گے۔ مکمل AI کے لیے پروفائل سے سائن ان کریں۔',
      ),
};

/// English text for source strings that are written in Roman Urdu,
/// used when the app language is English.
const Map<String, String> kRomanToEnglish = {
  'AI likh raha hai…': 'AI is writing…',
  'Aaj ka hisaab shuru karein dost': 'Start today\'s records, friend',
  'Aap ne kuch likha hai jo abhi save nahi hua. ':
      'You have typed something that has not been saved yet. ',
  'Ab tak diya': 'Paid so far',
  'Abhi nahi': 'Not now',
  'Banday / muddat': 'Members / duration',
  'Baqi dena hai': 'Still to pay',
  'Bill overdue hai': 'Bill is overdue',
  'Bol kar ya likh kar entry add karein, ya apne ':
      'Add an entry by speaking or typing, or your ',
  'Cash hisaab': 'Cash ledger',
  'Cash hisaab aur lene/dene khata se prefill hain — ':
      'Cash ledger and amounts to receive/pay are prefilled from the ledger — ',
  'Committee ki bari!': 'It\'s your committee turn!',
  'Committee ki qistein, pot aur apni bari yahan ':
      'Committee instalments, pot and your turn here ',
  'Committee qist overdue hai': 'Committee instalment is overdue',
  'Committee qist reminders': 'Committee instalment reminders',
  'Committee, qistein aur linked transactions delete ho jayengi. 30 din tak Trash se wapas aa sakti hai.': 'The committee, its qists and linked transactions will be deleted. It can be restored from Trash for 30 days.',
  'Confirm karein — waqt aa gaya hai': 'Please confirm — the time has come',
  'Delete kar dein': 'Delete it',
  'Delete ki hui entries wapas': 'Restore deleted entries',
  'Dene / lene ka hisaab': 'Amounts to pay / receive',
  'Due date hatayein': 'Remove due date',
  'Entry save karein?': 'Save this entry?',
  'Har mahine qist': 'Monthly instalment',
  'Ho gaya — khata entry ban gayi, balance update ho gaya ✅':
      'Done — khata entry created, balance updated ✅',
  'Is mahine aapki committee ki bari hai 🎉':
      'This month is your committee turn 🎉',
  'Jis date ko paise wapas karne hain, us se pehle yaad dilayenge':
      'We will remind you before the date the money has to be returned',
  'Khata entry deleted': 'Khata entry deleted',
  'Khata · Committee · Zakat': 'Khata · Committee · Zakat',
  'Kisi se paise liye ya kisi ko diye — yahan hisaab ':
      'Money borrowed from or lent to someone — ledger here ',
  'Kul zakatable maal': 'Total zakatable wealth',
  'Menu (☰) → Committee / BC se edit kar lein, dost!':
      'Edit it from Menu (☰) → Committee / BC, friend!',
  'Meri bari': 'My turn',
  'Meri bari (month number)': 'My turn (month number)',
  'Monthly qist': 'Monthly instalment',
  'Muddat bandon ke barabar mahine hogi; pot = banday × qist.':
      'Duration will be as many months as members; pot = members × instalment.',
  'Net maal nisab se kam hai — is hisaab par zakat nahi banti.':
      'Net wealth is below nisab — no zakat is due on this calculation.',
  'Nisab (sona 87.48g / chandi 612.36g) par 2.5%. ':
      '2.5% on nisab (gold 87.48g / silver 612.36g). ',
  'Nisab par 2.5% hisaab': '2.5% calculation on nisab',
  'Nisab: Chandi 612.36g': 'Nisab: Silver 612.36g',
  'Nisab: Sona 87.48g': 'Nisab: Gold 87.48g',
  'No udhar yet': 'No credit yet',
  'Plan tab mein ja kar goal/budget/bill edit ':
      'Go to the Plan tab to edit goal/budget/bill ',
  'Pot (kul raqam)': 'Pot (total amount)',
  'Pot mil chuka hai': 'Pot already received',
  'Qarz minus kar ke (net)': 'After subtracting debt (net)',
  'Qist aur apni bari se pehle yaad dilayenge':
      'We will remind you before the instalment and your turn',
  'Qist aur pot savings ki tarah hain — income/kharcha reports mein nahi aate, sirf account balance badalta hai.': 'Instalments and the pot are like savings — they do not appear in income/expense reports, only the account balance changes.',
  'Qist de di': 'Instalment paid',
  'Qistein, pot aur apni bari': 'Qists, pot and your turn',
  'Reminders is phone par aayenge — bill due hone se ':
      'Reminders will come on this phone — before a bill is due ',
  'Restore kar diya ✅': 'Restored ✅',
  'Saari khata entries aur unki linked transactions ':
      'All khata entries and their linked transactions ',
  'Sirf cash ka hisaab hai — bank, Easypaisa ya ':
      'Only cash ledger — bank, Easypaisa or ',
  'Total banday (members)': 'Total members',
  'Total dene hain': 'Total to pay',
  'Total lene hain': 'Total to receive',
  'Trash khaali hai. Delete ki hui cheezein 30 din tak ':
      'Trash is empty. Deleted items for 30 days ',
  'Udhar khata due reminders': 'Ledger due reminders',
  'Udhar overdue hai': 'Credit is overdue',
  'Udhar wapsi yaad dehani': 'Credit repayment reminder',
  'Undo qist': 'Undo instalment',
  'Upcoming entry cancel kar di': 'Upcoming entry cancelled',
  'Upcoming entry delete kar di': 'Upcoming entry deleted',
  'Wapsi ki date (due date, optional)': 'Repayment date (due date, optional)',
  'Ye AI financial adviser nahi hai, sirf aapki madad ':
      'This AI is not a financial adviser, it only helps you ',
  'Zakat banti hai': 'Zakat is due',
  'Zakat banti hai (2.5%)': 'Zakat is due (2.5%)',
  'Zakat hisaab save kar liya ✅': 'Zakat calculation saved ✅',
  'Zakat ka hisaab karein': 'Calculate zakat',
  'Zakat ka waqt qareeb hai': 'Zakat time is near',
  'Zakat tab farz hoti hai jab maal nisab par ya us se zyada ':
      'Zakat becomes obligatory when wealth is at or above nisab ',
  'Zakatable maal': 'Zakatable wealth',
  'Zakatable maal (aakhri hisaab)': 'Zakatable wealth (last calculation)',
  'ke liye hai. Message bhejte hi entry add ho jati hai — card par Undo/Edit hai.': 'to help you. Sending a message adds the entry at once — Undo/Edit is on the card.',
  'Goal complete ho gaya': 'Goal complete',
  'Bol kar ya likh kar entry add karein, ya apne records ke baare mein poochhein.':
      'Add an entry by speaking or typing, or ask about your records.',
  'Cash hisaab aur lene/dene khata se prefill hain — badal sakte hain. Aaj ka sona/chandi rate app khud le aata hai (international rate PKR mein, source + date neeche); Pakistan sarafa rate thora zyada ho sakta hai, wo ho to khud likh dein. AI chat mein "zakat kitni banti hai" likhne se AI khud rate le kar hisaab kar dega.': 'Cash and amounts to receive/pay are prefilled from the ledger — you can change them. The app fetches today\'s gold/silver rate itself (international rate in PKR, source + date below); the Pakistan sarafa rate can be a little higher, enter it yourself if you have it. Writing "how much zakat is due" in AI chat makes the AI fetch the rate and calculate itself.',
  'Committee ki qistein, pot aur apni bari yahan track karein. AI chat mein "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai" likhne se bhi ban jati hai.': 'Track committee instalments, the pot and your turn here. Writing "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai" in AI chat also creates it.',
  'Kisi se paise liye ya kisi ko diye — yahan hisaab rakhein. AI chat mein "Ahmed se 5000 udhar liye" likhne se bhi entry ban jati hai.': 'Money borrowed from or lent to someone — keep the ledger here. Writing "Ahmed se 5000 udhar liye" in AI chat also creates an entry.',
  'Nisab (sona 87.48g / chandi 612.36g) par 2.5%. Cash aur khata se prefill ho jayega; aaj ka sona/chandi rate app khud le aata hai.': '2.5% above nisab (gold 87.48g / silver 612.36g). Cash and ledger amounts are prefilled; the app fetches today\'s gold/silver rate itself.',
  'Menu (☰) → Plan mein ja kar goal/budget/bill edit kar lein, dost!':
      'Edit the goal/budget/bill from Menu (☰) → Plan, friend!',
  'Reminders is phone par aayenge — bill due hone se pehle aur udhar wapas karne ki date par. Pehli dafa phone permission mangega; mana kar dein to kuch nahi aayega, app phir bhi chalegi.': 'Reminders will come on this phone — before a bill is due and on the date money has to be returned. The phone will ask permission the first time; if you decline nothing will arrive, and the app still works.',
  'Saari khata entries aur unki linked transactions delete ho jayengi. Undo se wapas aa sakti hain.': 'All ledger entries and their linked transactions will be deleted. Undo can bring them back.',
  'Trash khaali hai. Delete ki hui cheezein 30 din tak yahan rehti hain, phir khud saaf ho jati hain.': 'Trash is empty. Deleted items stay here for 30 days, then are cleaned up automatically.',
  'Committee qist tomorrow': 'Committee instalment tomorrow',
  'Committee qist today': 'Committee instalment today',
  'Borrowed (udhar liye)': 'Borrowed',
  'Lent (udhar diye)': 'Lent',
  'Add udhar entry': 'Add ledger entry',
  '{name} qist {amount}': '{name} instalment {amount}',
};
