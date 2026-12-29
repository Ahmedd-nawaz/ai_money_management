import '../../app/strings.dart';
import '../../core/calculations.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../zakat/metal_rates.dart';

/// Phase 14 guided zakat in AI chat; Phase 15 (Ahmed): the AI asks
/// only how much gold/silver the user has and fetches today's rate
/// itself (metal_rates.dart) — "user khud kabhi nahi bataye ga".
/// Manual rate entry remains as override / offline fallback. The
/// rate is never invented: fetched rates carry source + date.
///
/// Rate facts (researched 2026-12-28): Pakistan quotes 24K gold and
/// silver per tola (APGJSA daily announcement, republished by
/// news; local sarafa can differ a little). 1 tola = 11.6638g.
/// 22K value = 24K rate x 22/24; making charges are not zakatable
/// value. No free no-key APGJSA API exists, so fetched rates are
/// international spot converted to PKR, labelled as such.
const double gramsPerTola = 11.6638;

enum ZakatChatStep { gold, silver, goldRate, silverRate, done }

class ZakatChatState {
  const ZakatChatState({
    this.step = ZakatChatStep.gold,
    this.goldGrams,
    this.goldKarat = 24,
    this.silverGrams,
    this.goldRatePerTolaMinor,
    this.silverRatePerTolaMinor,
    this.rateDateLabel,
    this.rateSource,
  });

  final ZakatChatStep step;

  /// Pure-gold-equivalent grams are derived at compute time from
  /// [goldGrams] x karat/24; stored grams are as the user said.
  final double? goldGrams;
  final int goldKarat;
  final double? silverGrams;
  final int? goldRatePerTolaMinor;
  final int? silverRatePerTolaMinor;
  final String? rateDateLabel;
  final String? rateSource;

  ZakatChatState copyWith({
    ZakatChatStep? step,
    double? goldGrams,
    int? goldKarat,
    double? silverGrams,
    int? goldRatePerTolaMinor,
    int? silverRatePerTolaMinor,
    String? rateDateLabel,
    String? rateSource,
  }) => ZakatChatState(
    step: step ?? this.step,
    goldGrams: goldGrams ?? this.goldGrams,
    goldKarat: goldKarat ?? this.goldKarat,
    silverGrams: silverGrams ?? this.silverGrams,
    goldRatePerTolaMinor: goldRatePerTolaMinor ?? this.goldRatePerTolaMinor,
    silverRatePerTolaMinor:
        silverRatePerTolaMinor ?? this.silverRatePerTolaMinor,
    rateDateLabel: rateDateLabel ?? this.rateDateLabel,
    rateSource: rateSource ?? this.rateSource,
  );

  Map<String, dynamic> toJson() => {
    'step': step.name,
    'goldGrams': goldGrams,
    'goldKarat': goldKarat,
    'silverGrams': silverGrams,
    'goldRatePerTolaMinor': goldRatePerTolaMinor,
    'silverRatePerTolaMinor': silverRatePerTolaMinor,
    'rateDateLabel': rateDateLabel,
    'rateSource': rateSource,
  };

  factory ZakatChatState.fromJson(Map<String, dynamic> j) => ZakatChatState(
    step: ZakatChatStep.values.byName(j['step'] as String? ?? 'gold'),
    goldGrams: (j['goldGrams'] as num?)?.toDouble(),
    goldKarat: (j['goldKarat'] as num?)?.toInt() ?? 24,
    silverGrams: (j['silverGrams'] as num?)?.toDouble(),
    goldRatePerTolaMinor: (j['goldRatePerTolaMinor'] as num?)?.toInt(),
    silverRatePerTolaMinor: (j['silverRatePerTolaMinor'] as num?)?.toInt(),
    rateDateLabel: j['rateDateLabel'] as String?,
    rateSource: j['rateSource'] as String?,
  );

  int get goldRatePerGramMinor =>
      ((goldRatePerTolaMinor ?? 0) / gramsPerTola).round();
  int get silverRatePerGramMinor =>
      ((silverRatePerTolaMinor ?? 0) / gramsPerTola).round();
  double get pureGoldGrams => (goldGrams ?? 0) * goldKarat / 24;
}

bool isZakatChatIntent(String text) {
  final lower = text.toLowerCase();
  return lower.contains('zakat') || lower.contains('زکو');
}

bool _isNoneAnswer(String lower) =>
    RegExp(r'\b(nahi|nhi|nahin|zero|koi nahi|bilkul nahi|none|no)\b')
        .hasMatch(lower) &&
    !RegExp(r'\d').hasMatch(lower);

double? _firstNumber(String text) {
  final match = RegExp(r'(\d[\d,]*(?:\.\d+)?)').firstMatch(text);
  if (match == null) return null;
  return double.tryParse(match.group(1)!.replaceAll(',', ''));
}

/// Parses a weight answer: "2 tola", "10 gram", "dhai tola",
/// "nahi hai". Returns grams, 0 for none, null if unclear.
double? parseWeightGrams(String text) {
  final lower = text.toLowerCase();
  if (_isNoneAnswer(lower)) return 0;
  double? value = _firstNumber(lower);
  value ??= switch (true) {
    _ when lower.contains('dhai') => 2.5,
    _ when lower.contains('dedh') => 1.5,
    _ when lower.contains('aadha') || lower.contains('adha') => 0.5,
    _ when lower.contains('aik') || lower.contains('ek ') => 1,
    _ when lower.contains('do ') => 2,
    _ when lower.contains('teen') => 3,
    _ when lower.contains('char') || lower.contains('chaar') => 4,
    _ when lower.contains('paanch') || lower.contains('panch') => 5,
    _ => null,
  };
  if (value == null) return null;
  if (lower.contains('tola') || lower.contains('تولہ')) {
    return value * gramsPerTola;
  }
  return value; // grams assumed; question asks gram/tola explicitly
}

int? parseKarat(String text) {
  final match = RegExp(r'\b(24|22|21|18)\s*(k|karat|carat)?\b')
      .firstMatch(text.toLowerCase());
  return match == null ? null : int.parse(match.group(1)!);
}

/// Parses a per-tola rate answer in rupees: "382536", "3 lakh 82
/// hazar", "4652 per tola". Returns minor units.
int? parseRatePerTolaMinor(String text) {
  final lower = text.toLowerCase().replaceAll(',', '');
  var total = 0.0;
  var matched = false;
  for (final m in RegExp(
    r'(\d+(?:\.\d+)?)\s*(lakh|lac|hazar|thousand|k)?',
  ).allMatches(lower)) {
    final value = double.tryParse(m.group(1)!);
    if (value == null) continue;
    matched = true;
    total += switch (m.group(2)) {
      'lakh' || 'lac' => value * 100000,
      'hazar' || 'thousand' || 'k' => value * 1000,
      _ => value,
    };
  }
  if (!matched || total <= 0) return null;
  return (total * 100).round();
}

/// Money already known from the app, split like the calculator.
({int cashMinor, int bankMinor, int receivablesMinor, int debtsMinor})
zakatAppMoney(AppData data) {
  // Phase 15 cash-only hisaab.
  var cash = 0;
  for (final account in data.accounts) {
    cash += Calc.accountBalance(data, account);
  }
  const bank = 0;
  final (dene, lene) = Calc.khataTotals(data);
  return (
    cashMinor: cash < 0 ? 0 : cash,
    bankMinor: bank < 0 ? 0 : bank,
    receivablesMinor: lene,
    debtsMinor: dene,
  );
}

String zakatOpeningQuestion(AppData data) {
  final money = zakatAppMoney(data);
  final currency = data.settings.currencyCode;
  String fmt(int minor) => Money.format(minor, currency);
  return trTemplate(
    'Of course friend, let us calculate zakat 🤲\n'
    'From the app I found: cash {cash}, to receive in the ledger {receivables}, to pay {debts} (debt will be subtracted).\n'
    "I will fetch today's gold/silver rate myself, you never need to tell me the rate. First tell me: how much gold do you have? "
    'Write in grams or tola, for example "2 tola 22 karat" or '
    '"10 gram". If you have no gold, write "none".',
    {
      'cash': fmt(money.cashMinor),
      'receivables': fmt(money.receivablesMinor),
      'debts': fmt(money.debtsMinor),
    },
  );
}

String zakatRateHelp() => tr(
  'I will try to fetch the rate myself (international rate in PKR, with source and date). '
  "Pakistan's sarafa rate (announced daily by APGJSA) can be a little higher — if you have today's sarafa rate, write it and I will use that. 1 tola = 11.6638 grams.",
);

/// Phase 15: complete the flow with fetched rates (per-tola minor
/// units), recording source + date for the reply.
ZakatChatState applyFetchedRates(ZakatChatState state, MetalRates rates) =>
    state.copyWith(
      step: ZakatChatStep.done,
      goldRatePerTolaMinor: (rates.gold24PerTolaPkr * 100).round(),
      silverRatePerTolaMinor: (rates.silverPerTolaPkr * 100).round(),
      rateDateLabel: rateDateLabel(rates.fetchedAt),
      rateSource: rates.source,
    );

/// Direct "aaj sona ka rate kitna hai" answer from fetched rates.
String metalRateAnswer(MetalRates rates, String currency) {
  String fmt(double rupees) => Money.format((rupees * 100).round(), currency);
  final cached = rates.fromCache && !rates.isToday;
  return trTemplate(
    "I fetched today's rate friend ✨ ({date}, source: {source}{cached})\n"
    '• Gold 24K: {gold24Tola} per tola ({gold24Gram} per gram)\n'
    '• Gold 22K: {gold22Tola} per tola ({gold22Gram} per gram)\n'
    '• Silver: {silverTola} per tola ({silverGram} per gram)\n'
    'Note: this is the international rate in PKR; the Pakistan sarafa (APGJSA) rate is a little higher. '
    'For zakat write "how much zakat is due" and I will calculate with this rate — if you have the sarafa rate you can give that too.',
    {
      'date': rateDateLabel(rates.fetchedAt),
      'source': rates.source,
      'cached': cached
          ? tr(', this is cached — no fresh rate found online')
          : '',
      'gold24Tola': fmt(rates.gold24PerTolaPkr),
      'gold24Gram': fmt(rates.gold24PerGramPkr),
      'gold22Tola': fmt(rates.gold22PerTolaPkr),
      'gold22Gram': fmt(rates.gold22PerGramPkr),
      'silverTola': fmt(rates.silverPerTolaPkr),
      'silverGram': fmt(rates.silverPerGramPkr),
    },
  );
}

bool isMetalRateQuestion(String text) {
  final lower = text.toLowerCase();
  final metal =
      lower.contains('sona') ||
      lower.contains('gold') ||
      lower.contains('chandi') ||
      lower.contains('silver') ||
      lower.contains('سونا') ||
      lower.contains('چاندی');
  final rate =
      lower.contains('rate') ||
      lower.contains('qemat') ||
      lower.contains('qeemat') ||
      lower.contains('price') ||
      lower.contains('kitna') ||
      lower.contains('bhao');
  return metal && rate && !lower.contains('zakat');
}

/// Advances the guided flow with the user's reply. Returns the
/// next state and the AI's reply; when step becomes done the
/// caller computes + saves via [computeZakatFromChat].
(ZakatChatState, String) advanceZakatChat(
  ZakatChatState state,
  String text,
  AppData data,
) {
  final lower = text.toLowerCase();
  if (RegExp(r'\b(cancel|band karo|rehne do|stop)\b').hasMatch(lower)) {
    return (
      state.copyWith(step: ZakatChatStep.done),
      tr(
        'Okay friend, I stopped the zakat calculation here. Whenever you like, write "how much zakat is due" to start again.',
      ),
    );
  }
  switch (state.step) {
    case ZakatChatStep.gold:
      final grams = parseWeightGrams(text);
      if (grams == null) {
        return (
          state,
          tr(
            'I did not understand friend — how much gold is there? Write in grams or tola, for example "2 tola" or "10 gram". If none, write "none".',
          ),
        );
      }
      final karat = parseKarat(text) ?? 24;
      final next = state.copyWith(
        step: ZakatChatStep.silver,
        goldGrams: grams,
        goldKarat: karat,
      );
      return (
        next,
        grams == 0
            ? tr(
                'Okay, no gold. And how much silver is there? Tell me in grams or tola, or write "none".',
              )
            : trTemplate(
                'Noted: gold {grams} grams ({karat} karat). And how much silver is there? Tell me in grams or tola, or write "none".',
                {'grams': grams.toStringAsFixed(2), 'karat': '$karat'},
              ),
      );
    case ZakatChatStep.silver:
      final grams = parseWeightGrams(text);
      if (grams == null) {
        return (
          state,
          tr(
            'How much silver is there friend? Write in grams or tola, for example "5 tola". If none, write "none".',
          ),
        );
      }
      final withSilver = state.copyWith(silverGrams: grams);
      if ((withSilver.goldGrams ?? 0) > 0) {
        return (
          withSilver.copyWith(step: ZakatChatStep.goldRate),
          trTemplate(
            "Now tell me today's gold rate — how much is 24 karat per tola? {help}",
            {'help': zakatRateHelp()},
          ),
        );
      }
      return (
        withSilver.copyWith(step: ZakatChatStep.silverRate),
        trTemplate(
          "Now tell me today's silver rate — how much per tola? {help}",
          {'help': zakatRateHelp()},
        ),
      );
    case ZakatChatStep.goldRate:
      final rate = parseRatePerTolaMinor(text);
      if (rate == null || rate < 1000000) {
        return (
          state,
          tr(
            'I did not understand that rate friend. Write 24 karat gold per tola in rupees, for example "382536" or "3 lakh 82 hazar".',
          ),
        );
      }
      final next = state.copyWith(goldRatePerTolaMinor: rate);
      if ((next.silverGrams ?? 0) > 0 || next.silverRatePerTolaMinor == null) {
        // Silver nisab basis needs the silver rate even with no
        // silver owned.
        return (
          next.copyWith(step: ZakatChatStep.silverRate),
          tr(
            "Thank you. Now tell me today's silver rate per tola (nisab is on silver), for example \"4652\".",
          ),
        );
      }
      return (next.copyWith(step: ZakatChatStep.done), '');
    case ZakatChatStep.silverRate:
      final rate = parseRatePerTolaMinor(text);
      if (rate == null || rate < 10000) {
        return (
          state,
          tr(
            'I did not understand the silver rate friend. Write per tola in rupees, for example "4652".',
          ),
        );
      }
      return (
        state.copyWith(step: ZakatChatStep.done, silverRatePerTolaMinor: rate),
        '',
      );
    case ZakatChatStep.done:
      return (state, '');
  }
}

/// Final computation + record to save (silver nisab basis, the
/// calculator default for mixed wealth).
({ZakatResult result, ZakatRecord record, String reply}) computeZakatFromChat(
  ZakatChatState state,
  AppData data,
  DateTime now,
) {
  final money = zakatAppMoney(data);
  final currency = data.settings.currencyCode;
  String fmt(int minor) => Money.format(minor, currency);
  final result = Calc.zakat(
    cashMinor: money.cashMinor,
    bankMinor: money.bankMinor,
    goldGrams: state.pureGoldGrams,
    goldRateMinorPerGram: state.goldRatePerGramMinor,
    silverGrams: state.silverGrams ?? 0,
    silverRateMinorPerGram: state.silverRatePerGramMinor,
    inventoryMinor: 0,
    receivablesMinor: money.receivablesMinor,
    investmentsMinor: 0,
    debtsMinor: money.debtsMinor,
    basis: 'silver',
  );
  final record = ZakatRecord(
    id: newId(),
    createdAt: now,
    cashMinor: money.cashMinor,
    bankMinor: money.bankMinor,
    goldGrams: state.pureGoldGrams,
    goldRateMinorPerGram: state.goldRatePerGramMinor,
    silverGrams: state.silverGrams ?? 0,
    silverRateMinorPerGram: state.silverRatePerGramMinor,
    receivablesMinor: money.receivablesMinor,
    debtsMinor: money.debtsMinor,
    basis: 'silver',
    netMinor: result.netMinor,
    nisabMinor: result.nisabMinor,
    zakatMinor: result.zakatMinor,
  );
  final rateNote = [
    if (state.goldRatePerTolaMinor != null)
      trTemplate('gold rate {rate}/tola', {
        'rate': fmt(state.goldRatePerTolaMinor!),
      }),
    if (state.silverRatePerTolaMinor != null)
      trTemplate('silver rate {rate}/tola', {
        'rate': fmt(state.silverRatePerTolaMinor!),
      }),
  ].join(', ');
  final goldDetail = (state.goldGrams ?? 0) > 0
      ? trTemplate(' ({grams}g, {karat} karat)', {
          'grams': state.goldGrams!.toStringAsFixed(2),
          'karat': '${state.goldKarat}',
        })
      : '';
  final rateLine = state.rateSource != null
      ? trTemplate(
          'I fetched the rate myself ({rates}, {date}, source: {source}). If the sarafa rate differs, tell me and I will recalculate.',
          {
            'rates': rateNote,
            'date': state.rateDateLabel ?? formatDate(now),
            'source': state.rateSource!,
          },
        )
      : trTemplate('You gave the rate ({rates}, {date}).', {
          'rates': rateNote,
          'date': formatDate(now),
        });
  final reply = trTemplate(
    'Calculation done friend 🤲\n'
    '• Cash: {cash}\n'
    '• Gold: {gold}{goldDetail}\n'
    '• Silver: {silver}\n'
    '• To receive: {receivables} · To pay (subtracted): {debts}\n'
    '• Zakatable wealth: {net}\n'
    '• Nisab (silver 612.36g): {nisab}\n'
    '{zakatLine}\n'
    '{rateLine} '
    'I saved this calculation — history is in menu (☰) → Zakat calculator.\n'
    'Note: this is a calculator, not a fatwa. Zakat is obligatory when wealth stays at nisab for a full lunar year (haul); please confirm with a scholar of your school.',
    {
      'cash': fmt(money.cashMinor + money.bankMinor),
      'gold': fmt(result.goldValueMinor),
      'goldDetail': goldDetail,
      'silver': fmt(result.silverValueMinor),
      'receivables': fmt(money.receivablesMinor),
      'debts': fmt(money.debtsMinor),
      'net': fmt(result.netMinor),
      'nisab': fmt(result.nisabMinor),
      'zakatLine': result.eligible
          ? trTemplate('• Zakat (2.5%): {amount}', {
              'amount': fmt(result.zakatMinor),
            })
          : tr('• Below nisab, no zakat is due on this calculation.'),
      'rateLine': rateLine,
    },
  );
  return (result: result, record: record, reply: reply);
}
