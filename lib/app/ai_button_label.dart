import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Alternating label for the Home AI button (Ahmed, Phase 10):
/// "Ask AI" on one app open, "Add expense using AI" on the next,
/// flipping on every cold start — never on a timer or tab switch.
///
/// The stored value is the label for the NEXT launch. Each launch
/// reads it, shows it, and stores the other one, so force-closing
/// and reopening the app always flips the label.
abstract final class AiButtonLabel {
  static const String askAi = 'Ask AI';
  static const String addExpense = 'Add expense using AI';
  static const String _prefsKey = 'ai_button_label_next';

  /// Label to show for this launch; also persists the opposite
  /// label for the next launch. First ever launch shows [askAi].
  static String nextForLaunch(SharedPreferences prefs) {
    final stored = prefs.getString(_prefsKey);
    final current = stored == addExpense ? addExpense : askAi;
    prefs.setString(_prefsKey, current == askAi ? addExpense : askAi);
    return current;
  }
}

/// Overridden in main() with this launch's label. Defaults to
/// [AiButtonLabel.askAi] in tests / unconfigured runs.
final aiButtonLabelProvider = Provider<String>((ref) => AiButtonLabel.askAi);
