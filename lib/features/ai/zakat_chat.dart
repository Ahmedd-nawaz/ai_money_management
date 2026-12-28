import '../../core/calculations.dart';
import '../../core/models.dart';
import '../../core/money.dart';

/// Phase 14 guided zakat in AI chat (Ahmed): the AI asks how much
/// gold/silver the user has, explains how to check today's rate,
/// takes the rate from the user (never invents a live rate), and
/// combines it with money already in the app (accounts + khata
/// lene/dene). Multi-turn state persists with the chat.
///
/// Rate facts (researched 2026-12-28, docs/PHASE_14_SETUP.md):
/// Pakistan quotes 24K gold and silver per tola (All Pakistan
/// Sarafa Gems & Jewellers Association daily announcement, also
/// reported by news; local sarafa bazaar board can differ a
/// little). 1 tola = 11.6638g. 22K value = 24K rate x 22/24;
/// making charges are not zakatable value. No free authoritative
/// API exists, so the rate is always user-provided and dated.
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

  ZakatChatState copyWith({
    ZakatChatStep? step,
    double? goldGrams,
    int? goldKarat,
    double? silverGrams,
    int? goldRatePerTolaMinor,
    int? silverRatePerTolaMinor,
    String? rateDateLabel,
  }) => ZakatChatState(
    step: step ?? this.step,
    goldGrams: goldGrams ?? this.goldGrams,
    goldKarat: goldKarat ?? this.goldKarat,
    silverGrams: silverGrams ?? this.silverGrams,
    goldRatePerTolaMinor: goldRatePerTolaMinor ?? this.goldRatePerTolaMinor,
    silverRatePerTolaMinor:
        silverRatePerTolaMinor ?? this.silverRatePerTolaMinor,
    rateDateLabel: rateDateLabel ?? this.rateDateLabel,
  );

  Map<String, dynamic> toJson() => {
    'step': step.name,
    'goldGrams': goldGrams,
    'goldKarat': goldKarat,
    'silverGrams': silverGrams,
    'goldRatePerTolaMinor': goldRatePerTolaMinor,
    'silverRatePerTolaMinor': silverRatePerTolaMinor,
    'rateDateLabel': rateDateLabel,
  };

  factory ZakatChatState.fromJson(Map<String, dynamic> j) => ZakatChatState(
    step: ZakatChatStep.values.byName(j['step'] as String? ?? 'gold'),
    goldGrams: (j['goldGrams'] as num?)?.toDouble(),
    goldKarat: (j['goldKarat'] as num?)?.toInt() ?? 24,
    silverGrams: (j['silverGrams'] as num?)?.toDouble(),
    goldRatePerTolaMinor: (j['goldRatePerTolaMinor'] as num?)?.toInt(),
    silverRatePerTolaMinor: (j['silverRatePerTolaMinor'] as num?)?.toInt(),
    rateDateLabel: j['rateDateLabel'] as String?,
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
  var cash = 0;
  var bank = 0;
  for (final account in data.accounts) {
    final balance = Calc.accountBalance(data, account);
    if (account.preset == 'cash' || account.type == AccountType.cash) {
      cash += balance;
    } else {
      bank += balance;
    }
  }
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
  return 'Zaroor dost, zakat ka hisaab karte hain 🤲\n'
      'App se mujhe ye mil gaya hai: cash ${fmt(money.cashMinor)}, '
      'bank/wallet ${fmt(money.bankMinor)}, khata mein lene hain '
      '${fmt(money.receivablesMinor)}, dene hain '
      '${fmt(money.debtsMinor)} (qarz minus hoga).\n'
      'Pehle ye bata dein: aap ke paas sona kitna hai? '
      'Gram ya tola mein likh dein, maslan "2 tola 22 karat" ya '
      '"10 gram". Sona nahi hai to "nahi hai" likh dein.';
}

String zakatRateHelp() =>
    'Rate aise milega: Pakistan mein sona/chandi ka rate roz '
    'All Pakistan Sarafa Association announce karti hai, khabron '
    'mein "gold rate per tola" likha aata hai; apne shehar ke '
    'sarafa bazaar / sunar se bhi confirm kar sakte hain. '
    '1 tola = 11.6638 gram hota hai, main per-gram khud nikaal '
    'lunga. Rate main khud invent nahi karta, aap jo rate dein '
    'ge wahi use hoga.';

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
      'Theek hai dost, zakat hisaab yahin rok diya. Jab chahein '
          '"zakat kitni banti hai" likh kar dobara shuru kar lein.',
    );
  }
  switch (state.step) {
    case ZakatChatStep.gold:
      final grams = parseWeightGrams(text);
      if (grams == null) {
        return (
          state,
          'Samajh nahi aaya dost — sona kitna hai, gram ya tola '
              'mein likh dein, maslan "2 tola" ya "10 gram". '
              'Nahi hai to "nahi hai" likh dein.',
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
            ? 'Theek hai, sona nahi hai. Aur chandi kitni hai? '
                  'Gram ya tola mein bata dein, nahi hai to '
                  '"nahi hai" likh dein.'
            : 'Note kar liya: sona ${grams.toStringAsFixed(2)} gram '
                  '($karat karat). Aur chandi kitni hai? Gram ya '
                  'tola mein bata dein, nahi hai to "nahi hai".',
      );
    case ZakatChatStep.silver:
      final grams = parseWeightGrams(text);
      if (grams == null) {
        return (
          state,
          'Chandi kitni hai dost? Gram ya tola mein likh dein, '
              'maslan "5 tola". Nahi hai to "nahi hai".',
        );
      }
      final withSilver = state.copyWith(silverGrams: grams);
      if ((withSilver.goldGrams ?? 0) > 0) {
        return (
          withSilver.copyWith(step: ZakatChatStep.goldRate),
          'Ab aaj ka sona rate bata dein — 24 karat per tola '
              'kitna hai? ${zakatRateHelp()}',
        );
      }
      return (
        withSilver.copyWith(step: ZakatChatStep.silverRate),
        'Ab aaj ka chandi rate bata dein — per tola kitna hai? '
            '${zakatRateHelp()}',
      );
    case ZakatChatStep.goldRate:
      final rate = parseRatePerTolaMinor(text);
      if (rate == null || rate < 1000000) {
        return (
          state,
          'Ye rate samajh nahi aaya dost. 24 karat sona per tola '
              'rupees mein likh dein, maslan "382536" ya '
              '"3 lakh 82 hazar".',
        );
      }
      final next = state.copyWith(goldRatePerTolaMinor: rate);
      if ((next.silverGrams ?? 0) > 0 || next.silverRatePerTolaMinor == null) {
        // Silver nisab basis needs the silver rate even with no
        // silver owned.
        return (
          next.copyWith(step: ZakatChatStep.silverRate),
          'Shukriya. Ab chandi ka aaj ka rate per tola bata dein '
              '(nisab chandi par rakha hai), maslan "4652".',
        );
      }
      return (next.copyWith(step: ZakatChatStep.done), '');
    case ZakatChatStep.silverRate:
      final rate = parseRatePerTolaMinor(text);
      if (rate == null || rate < 10000) {
        return (
          state,
          'Chandi rate samajh nahi aaya dost. Per tola rupees '
              'mein likh dein, maslan "4652".',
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
      'sona rate ${fmt(state.goldRatePerTolaMinor!)}/tola',
    if (state.silverRatePerTolaMinor != null)
      'chandi rate ${fmt(state.silverRatePerTolaMinor!)}/tola',
  ].join(', ');
  final reply =
      'Hisaab ho gaya dost 🤲\n'
      '• Cash + bank: ${fmt(money.cashMinor + money.bankMinor)}\n'
      '• Sona: ${fmt(result.goldValueMinor)}'
      '${(state.goldGrams ?? 0) > 0 ? ' (${state.goldGrams!.toStringAsFixed(2)}g, ${state.goldKarat} karat)' : ''}\n'
      '• Chandi: ${fmt(result.silverValueMinor)}\n'
      '• Lene hain: ${fmt(money.receivablesMinor)} · '
      'Dene hain (minus): ${fmt(money.debtsMinor)}\n'
      '• Zakatable maal: ${fmt(result.netMinor)}\n'
      '• Nisab (chandi 612.36g): ${fmt(result.nisabMinor)}\n'
      '${result.eligible ? '• Zakat (2.5%): ${fmt(result.zakatMinor)}' : '• Nisab se kam hai, is hisaab par zakat nahi banti.'}\n'
      'Rate aap ne diya tha ($rateNote, ${formatDate(now)}). '
      'Ye hisaab save kar diya hai — menu (☰) → Zakat calculator '
      'mein history mil jayegi.\n'
      'Note: ye calculator hai, fatwa nahi. Zakat tab wajib hoti '
      'hai jab maal nisab par poora lunar saal (haul) rahe; '
      'apne maslak ke aalim se confirm kar lein.';
  return (result: result, record: record, reply: reply);
}
