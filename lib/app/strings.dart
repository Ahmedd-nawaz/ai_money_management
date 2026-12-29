// ignore_for_file: prefer_interpolation_to_compose_strings
import 'package:material_ui/material_ui.dart';

import 'translations.dart';

/// Phase 14 language (Ahmed asked for an Urdu version the user can
/// switch). Three modes, evidence-based for Pakistan:
///  * 'en'    English (LTR)
///  * 'roman' Roman Urdu (LTR) — how most users type/chat
///  * 'ur'    Urdu script (RTL, Nastaliq font)
///
/// A typed hand-written string table (not ARB/gen-l10n) because
/// Roman Urdu is not a framework locale — Locale('ur') would force
/// RTL on Latin text — and because it keeps the zip workflow free
/// of generated-file churn. flutter_localizations still localizes
/// framework widgets (date pickers, dialogs) in Urdu mode.
/// Phase 16 (Ahmed, major language fix): EVERYTHING follows the
/// selected language. Typed getters below + tr() dictionary
/// (translations.dart) covering extracted UI strings incl. deep
/// forms/auth/privacy/errors. Money always uses
/// Western digits (0-9), as Pakistani fintech apps do.
/// Current language for context-free tr() (notifications, AI
/// confirmations, services). Set by MoneyApp on every build.
String currentAppLanguage = 'en';

String tr(String source) => AppStrings(currentAppLanguage).tr(source);

/// Template translation: source uses {name} placeholders; the
/// dictionary entry for the template carries word order per
/// language. Falls back to source template.
String trTemplate(String template, Map<String, String> vars) {
  var out = tr(template);
  vars.forEach((k, v) => out = out.replaceAll('{$k}', v));
  return out;
}

class AppStrings {
  const AppStrings(this.language);

  /// 'en' | 'roman' | 'ur'
  final String language;

  bool get isUrdu => language == 'ur';
  bool get isRoman => language == 'roman';
  TextDirection get direction => isUrdu ? TextDirection.rtl : TextDirection.ltr;
  Locale get locale => isUrdu ? const Locale('ur', 'PK') : const Locale('en');

  String _pick(String en, String roman, String ur) => switch (language) {
    'roman' => roman,
    'ur' => ur,
    _ => en,
  };

  /// Phase 16: translate any source UI string. English source ->
  /// Roman/Urdu via dictionary; Roman source -> English/Urdu.
  /// Unknown strings return source (completeness test guards UI).
  String tr(String source) {
    if (language == 'en') return kRomanToEnglish[source] ?? source;
    final entry = kUiTranslations[source];
    if (entry == null) return source;
    return language == 'roman' ? entry.$1 : entry.$2;
  }

  List<String> get aiPhrases => switch (language) {
    'roman' => const ['AI se poochho', 'Kharcha AI se likho', 'Zakat poochho'],
    'ur' => const ['AI سے پوچھیں', 'خرچ AI سے لکھیں', 'زکوٰۃ پوچھیں'],
    _ => const ['Ask AI', 'Add expense using AI', 'Ask about zakat'],
  };

  // Navigation / tabs
  String get home => _pick('Home', 'Ghar', 'ہوم');
  String get activity => _pick('Activity', 'Sargarmi', 'سرگرمی');
  String get plan => _pick('Plan', 'Plan', 'منصوبہ');
  String get insights => _pick('Insights', 'Jaiza', 'جائزہ');
  String get profile => _pick('Profile', 'Profile', 'پروفائل');
  String get menu => _pick('Menu', 'Menu', 'مینو');
  String get mainNavigation =>
      _pick('Main navigation', 'Main navigation', 'مرکزی نیویگیشن');

  // Menu drawer
  String get udharKhata => _pick('Udhar Khata', 'Udhar Khata', 'ادھار کھاتہ');
  String get committee =>
      _pick('Committee / BC', 'Committee / BC', 'کمیٹی / بی سی');
  String get zakatCalculator =>
      _pick('Zakat calculator', 'Zakat calculator', 'زکوٰۃ کیلکولیٹر');
  String get trash =>
      _pick('Trash (30 days)', 'Trash (30 din)', 'کوڑا دان (۳۰ دن)');
  String get settings => _pick('Settings', 'Settings', 'ترتیبات');
  String get menuSubtitle => _pick(
    'Plan, ledger, committee and zakat',
    'Plan, khata, committee aur zakat',
    'منصوبہ، کھاتہ، کمیٹی اور زکوٰۃ',
  );

  // Home
  String get totalBalance => _pick('Total balance', 'Kul balance', 'کل بیلنس');
  String get availableToSpend => _pick(
    'Available to spend',
    'Kharch ke liye available',
    'خرچ کے لیے دستیاب',
  );
  String get addExpense =>
      _pick('Add expense', 'Kharch add karein', 'خرچ شامل کریں');
  String get addIncome =>
      _pick('Add income', 'Aamdani add karein', 'آمدنی شامل کریں');
  String get upcomingBills =>
      _pick('Upcoming bills', 'Aanay walay bill', 'آنے والے بل');
  String get leftOfBudget => _pick('Left of budget', 'Budget baqi', 'بجٹ باقی');
  String get recentActivity =>
      _pick('Recent activity', 'Haal ki activity', 'حالیہ سرگرمی');
  String get seeAll => _pick('See all', 'Sab dekhein', 'سب دیکھیں');
  String get viewPlan => _pick('View plan', 'Plan dekhein', 'منصوبہ دیکھیں');
  String get viewBudgets =>
      _pick('View budgets', 'Budget dekhein', 'بجٹ دیکھیں');

  // Plan
  String get budgets => _pick('Budgets', 'Budget', 'بجٹ');
  String get savingsGoals =>
      _pick('Savings goals', 'Bachat ke hadaf', 'بچت کے اہداف');
  String get billsAndRecurring => _pick(
    'Bills and recurring',
    'Bill aur recurring',
    'بل اور بار بار کے اخراجات',
  );
  String get cashFlow30 => _pick(
    'Cash flow (next 30 days)',
    'Cash flow (aglay 30 din)',
    'کیش فلو (اگلے ۳۰ دن)',
  );
  String get add => _pick('Add', 'Add karein', 'شامل کریں');
  String get open => _pick('Open', 'Kholein', 'کھولیں');

  // Khata / committee / zakat headings
  String get upcomingDeneLene => _pick(
    'Upcoming (to pay / receive)',
    'Upcoming (dene / lene hain)',
    'آنے والے (دینے / لینے ہیں)',
  );
  String get hisaabHistory =>
      _pick('Ledger history', 'Hisaab history', 'حساب کی تاریخ');
  String get addEntry =>
      _pick('Add entry', 'Entry add karein', 'اندراج شامل کریں');
  String get monthlySchedule =>
      _pick('Monthly schedule', 'Mahina schedule', 'ماہانہ شیڈول');
  String get savedCalculations =>
      _pick('Saved calculations', 'Saved hisaab', 'محفوظ حساب');

  // Profile / settings
  String get account => _pick('Account', 'Account', 'اکاؤنٹ');
  String get preferences => _pick('Preferences', 'Tarjeehat', 'ترجیحات');
  String get appearance => _pick('Appearance', 'Shakal', 'ظاہری شکل');
  String get languageLabel => _pick('Language', 'Zubaan', 'زبان');
  String get languageSubtitle => _pick(
    'Everything, including AI chat, follows your language.',
    'Sab kuch, AI chat bhi, aapki zubaan mein hoga.',
    'سب کچھ، AI چیٹ بھی، آپ کی زبان میں ہوگا۔',
  );
  String get notifications => _pick('Notifications', 'Ittilaat', 'اطلاعات');
  String get dataAndPrivacy =>
      _pick('Data and privacy', 'Data aur privacy', 'ڈیٹا اور رازداری');
  String get cloudSync => _pick('Cloud sync', 'Cloud sync', 'کلاؤڈ سنک');

  // Common
  String get cancel => _pick('Cancel', 'Mansookh', 'منسوخ');
  String get save => _pick('Save', 'Save karein', 'محفوظ کریں');
  String get discard => _pick('Discard', 'Delete kar dein', 'حذف کر دیں');
  String get keepEditing =>
      _pick('Keep editing', 'Likhte rahein', 'لکھتے رہیں');
  String get close => _pick('Close', 'Band karein', 'بند کریں');
  String get undo => _pick('Undo', 'Wapas karein', 'واپس کریں');
  String get delete => _pick('Delete', 'Delete karein', 'حذف کریں');
  String get restore => _pick('Restore', 'Wapas layein', 'بحال کریں');
}

/// Makes [AppStrings] available as `context.strings` and rebuilds
/// dependents when the language changes.
class LanguageScope extends InheritedWidget {
  const LanguageScope({super.key, required this.strings, required super.child});

  final AppStrings strings;

  static AppStrings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LanguageScope>()?.strings ??
      const AppStrings('en');

  @override
  bool updateShouldNotify(LanguageScope old) =>
      old.strings.language != strings.language;
}

extension StringsContext on BuildContext {
  AppStrings get strings => LanguageScope.of(this);
}
