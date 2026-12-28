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
  'Mark paid': ('Paid mark karein', 'ادا شدہ نشان لگائیں'),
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
  'Make your first entry today and the hisaab comes alive': (
    'Aaj pehli entry kar dein, hisaab zinda ho jayega',
    'آج پہلا اندراج کریں، حساب زندہ ہو جائے گا',
  ),
  'Updated hisaab 1 day this week — a good start': (
    'Is haftay 1 din hisaab update kiya — shuruaat ho gayi',
    'اس ہفتے ۱ دن حساب اپڈیٹ کیا — شروعات ہو گئی',
  ),
  'Updated hisaab {days} days this week — great consistency 🔥': (
    'Is haftay {days} din hisaab update — zabardast consistency 🔥',
    'اس ہفتے {days} دن حساب اپڈیٹ — زبردست تسلسل 🔥',
  ),
  'Updated hisaab {days} days this week': (
    'Is haftay {days} din hisaab update kiya',
    'اس ہفتے {days} دن حساب اپڈیٹ کیا',
  ),
  'Today is the day to pay {name} {amount} dost 💸': (
    '{name} ko aaj {amount} dene ka din hai dost 💸',
    '{name} کو آج {amount} دینے کا دن ہے دوست 💸',
  ),
  'Today is the day to receive {amount} from {name} dost': (
    '{name} se aaj {amount} lene ka din hai dost',
    '{name} سے آج {amount} لینے کا دن ہے دوست',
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
  'Confirm in Menu (☰) → Udhar Khata and the hisaab updates itself.': (
    'Menu (☰) → Udhar Khata mein confirm kar dein, hisaab khud update ho jayega.',
    'مینو (☰) → ادھار کھاتہ میں تصدیق کریں، حساب خود اپڈیٹ ہو جائے گا۔',
  ),
  'I will remind you in time, do not worry.': (
    'Waqt par yaad dila dunga, fikar na karein.',
    'وقت پر یاد دلا دوں گا، فکر نہ کریں۔',
  ),
  'The {name} pot of {amount} is coming your way.': (
    '{name} ka pot {amount} milne wala hai.',
    '{name} کا پوٹ {amount} ملنے والا ہے۔',
  ),
  '{name} qist {amount}': ('{name} ki qist {amount}', '{name} کی قسط {amount}'),
  'Month {month} qist is due — tell the AI "committee ki qist de di" and I will note it.':
      (
        'Month {month} ki qist baqi hai — AI ko bol dein "committee ki qist de di", main note kar dunga.',
        'مہینہ {month} کی قسط باقی ہے — AI کو بول دیں "committee ki qist de di"، میں نوٹ کر دوں گا۔',
      ),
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
  'Tomorrow you pay {name} {amount} dost 💸': (
    '{name} ko kal {amount} dene hain dost 💸',
    '{name} کو کل {amount} دینے ہیں دوست 💸',
  ),
  'Tomorrow you receive {amount} from {name} dost': (
    '{name} se kal {amount} lene hain dost',
    '{name} سے کل {amount} لینے ہیں دوست',
  ),
  'You have to pay {name} {amount} — do not forget dost, tap Mark paid here and I will update the hisaab.':
      (
        '{name} ko {amount} dene hain — bhoolna mat dost, de diye to yahin se Mark paid kar dein, hisaab main update kar dunga.',
        '{name} کو {amount} دینے ہیں — بھولنا مت دوست، دے دیے تو یہیں سے Mark paid کر دیں، حساب میں اپڈیٹ کر دوں گا۔',
      ),
  'You have to receive {amount} from {name} — confirm here when it arrives and I will update the hisaab.':
      (
        '{name} se {amount} lene hain — mil jayein to yahin se confirm kar dein, hisaab main update kar dunga.',
        '{name} سے {amount} لینے ہیں — مل جائیں تو یہیں سے تصدیق کر دیں، حساب میں اپڈیٹ کر دوں گا۔',
      ),
  'You had to pay {name} {amount} dost': (
    '{name} ko {amount} dene thay dost',
    '{name} کو {amount} دینے تھے دوست',
  ),
  'You had to receive {amount} from {name} dost': (
    '{name} se {amount} lene thay dost',
    '{name} سے {amount} لینے تھے دوست',
  ),
  'Paid it? Confirm in one tap and the hisaab is clear.': (
    'De diye? Ek tap mein confirm kar dein, hisaab saaf ho jayega.',
    'دے دیے؟ ایک ٹیپ میں تصدیق کر دیں، حساب صاف ہو جائے گا۔',
  ),
  'Received it? Confirm in one tap and the hisaab is clear.': (
    'Mil gaye? Ek tap mein confirm kar dein, hisaab saaf ho jayega.',
    'مل گئے؟ ایک ٹیپ میں تصدیق کر دیں، حساب صاف ہو جائے گا۔',
  ),
  'Committee qist tomorrow': ('Committee qist kal hai', 'کمیٹی قسط کل ہے'),
  'Committee qist today': ('Committee qist aaj hai', 'کمیٹی قسط آج ہے'),
  '{name} month {month} qist {amount} is due {when}.': (
    '{name} month {month} qist {amount} {when} deni hai.',
    '{name} مہینہ {month} قسط {amount} {when} دینی ہے۔',
  ),
  'tomorrow ({date})': ('kal ({date})', 'کل ({date})'),
  'today': ('aaj', 'آج'),
  '{name} month {month} qist {amount} was due on {date}.': (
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
  'Done dost! Added ✅{note}': (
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
  'Done dost! Committee qist noted ✅': (
    'Ho gaya dost! Committee ki qist note kar li ✅',
    'ہو گیا دوست! کمیٹی کی قسط نوٹ کر لی ✅',
  ),
  'Done dost! Committee created 🎉': (
    'Ho gaya dost! Committee bana di 🎉',
    'ہو گیا دوست! کمیٹی بنا دی 🎉',
  ),
  'Noted dost, on {date} you have to pay {name} {amount}, I will remind you. Balance is still: {balance}.':
      (
        'Note kar liya dost, {date} ko {name} ko {amount} dene hain, yaad dila dunga. Abhi balance wahi hai: {balance}.',
        'نوٹ کر لیا دوست، {date} کو {name} کو {amount} دینے ہیں، یاد دلا دوں گا۔ ابھی بیلنس وہی ہے: {balance}۔',
      ),
  'Noted dost, on {date} you have to receive {amount} from {name}, I will remind you. Balance is still: {balance}.':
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
};

/// English text for source strings that are written in Roman Urdu,
/// used when the app language is English.
const Map<String, String> kRomanToEnglish = {
  'AI likh raha hai…': 'AI is writing…',
  'Aaj ka hisaab shuru karein dost': 'Start today\'s hisaab, friend',
  'Aap ne kuch likha hai jo abhi save nahi hua. ':
      'You have typed something that has not been saved yet. ',
  'Ab tak diya': 'Paid so far',
  'Abhi nahi': 'Not now',
  'Banday / muddat': 'Members / duration',
  'Baqi dena hai': 'Still to pay',
  'Bill overdue hai': 'Bill is overdue',
  'Bol kar ya likh kar entry add karein, ya apne ':
      'Add an entry by speaking or typing, or your ',
  'Cash hisaab': 'Cash hisaab',
  'Cash hisaab aur lene/dene khata se prefill hain — ':
      'Cash hisaab and amounts to receive/pay are prefilled from khata — ',
  'Committee ki bari!': 'It\'s your committee turn!',
  'Committee ki qistein, pot aur apni bari yahan ':
      'Committee qists, pot and your turn here ',
  'Committee qist overdue hai': 'Committee qist is overdue',
  'Committee qist reminders': 'Committee qist reminders',
  'Committee, qistein aur linked transactions delete ho jayengi. 30 din tak Trash se wapas aa sakti hai.': 'The committee, its qists and linked transactions will be deleted. It can be restored from Trash for 30 days.',
  'Confirm karein — waqt aa gaya hai': 'Please confirm — the time has come',
  'Delete kar dein': 'Delete it',
  'Delete ki hui entries wapas': 'Restore deleted entries',
  'Dene / lene ka hisaab': 'Amounts to pay / receive',
  'Due date hatayein': 'Remove due date',
  'Entry save karein?': 'Save this entry?',
  'Har mahine qist': 'Monthly qist',
  'Ho gaya — khata entry ban gayi, balance update ho gaya ✅':
      'Done — khata entry created, balance updated ✅',
  'Is mahine aapki committee ki bari hai 🎉':
      'This month is your committee turn 🎉',
  'Jis date ko paise wapas karne hain, us se pehle yaad dilayenge':
      'We will remind you before the date the money has to be returned',
  'Khata entry deleted': 'Khata entry deleted',
  'Khata · Committee · Zakat': 'Khata · Committee · Zakat',
  'Kisi se paise liye ya kisi ko diye — yahan hisaab ':
      'Money borrowed from or lent to someone — hisaab here ',
  'Kul zakatable maal': 'Total zakatable wealth',
  'Menu (☰) → Committee / BC se edit kar lein, dost!':
      'Edit it from Menu (☰) → Committee / BC, friend!',
  'Meri bari': 'My turn',
  'Meri bari (month number)': 'My turn (month number)',
  'Monthly qist': 'Monthly qist',
  'Muddat bandon ke barabar mahine hogi; pot = banday × qist.':
      'Duration will be as many months as members; pot = members × qist.',
  'Net maal nisab se kam hai — is hisaab par zakat nahi banti.':
      'Net wealth is below nisab — no zakat is due on this calculation.',
  'Nisab (sona 87.48g / chandi 612.36g) par 2.5%. ':
      '2.5% on nisab (gold 87.48g / silver 612.36g). ',
  'Nisab par 2.5% hisaab': '2.5% calculation on nisab',
  'Nisab: Chandi 612.36g': 'Nisab: Silver 612.36g',
  'Nisab: Sona 87.48g': 'Nisab: Gold 87.48g',
  'No udhar yet': 'No udhar yet',
  'Plan tab mein ja kar goal/budget/bill edit ':
      'Go to the Plan tab to edit goal/budget/bill ',
  'Pot (kul raqam)': 'Pot (total amount)',
  'Pot mil chuka hai': 'Pot already received',
  'Qarz minus kar ke (net)': 'After subtracting debt (net)',
  'Qist aur apni bari se pehle yaad dilayenge':
      'We will remind you before the qist and your turn',
  'Qist aur pot savings ki tarah hain — income/kharcha reports mein nahi aate, sirf account balance badalta hai.': 'Qist and pot are like savings — they do not appear in income/expense reports, only the account balance changes.',
  'Qist de di': 'Qist paid',
  'Qistein, pot aur apni bari': 'Qists, pot and your turn',
  'Reminders is phone par aayenge — bill due hone se ':
      'Reminders will come on this phone — before a bill is due ',
  'Restore kar diya ✅': 'Restored ✅',
  'Saari khata entries aur unki linked transactions ':
      'All khata entries and their linked transactions ',
  'Sirf cash ka hisaab hai — bank, Easypaisa ya ':
      'Only cash hisaab — bank, Easypaisa or ',
  'Total banday (members)': 'Total members',
  'Total dene hain': 'Total to pay',
  'Total lene hain': 'Total to receive',
  'Trash khaali hai. Delete ki hui cheezein 30 din tak ':
      'Trash is empty. Deleted items for 30 days ',
  'Udhar khata due reminders': 'Udhar khata due reminders',
  'Udhar overdue hai': 'Udhar is overdue',
  'Udhar wapsi yaad dehani': 'Udhar repayment reminder',
  'Undo qist': 'Undo qist',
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
};
