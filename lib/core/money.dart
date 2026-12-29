import 'package:intl/intl.dart';

import '../app/strings.dart';

/// Formatting and parsing helpers for integer minor-unit money.
abstract final class Money {
  // NumberFormat construction is comparatively expensive and format()
  // is called for every money label on every rebuild, so formatters
  // are cached per currency/precision instead of rebuilt per call.
  static final Map<String, NumberFormat> _formatters = {};
  static final Map<String, NumberFormat> _compactFormatters = {};
  static final RegExp _nonNumeric = RegExp(r'[^0-9.]');
  static final RegExp _extraDots = RegExp(r'\.(?=.*\.)');

  static String format(
    int minor,
    String currencyCode, {
    bool showSign = false,
  }) {
    final value = minor / 100;
    final decimalDigits = minor % 100 == 0 ? 0 : 2;
    final format = _formatters.putIfAbsent(
      '$currencyCode/$decimalDigits',
      () => NumberFormat.currency(
        name: currencyCode,
        symbol: '$currencyCode ',
        decimalDigits: decimalDigits,
      ),
    );
    final text = format.format(value.abs());
    if (minor < 0) return '-$text';
    if (showSign && minor > 0) return '+$text';
    return text;
  }

  /// Compact form for chart axes, e.g. "PKR 12.5K".
  static String compact(int minor, String currencyCode) {
    final value = minor / 100;
    final format = _compactFormatters.putIfAbsent(
      currencyCode,
      () => NumberFormat.compactCurrency(
        name: currencyCode,
        symbol: '$currencyCode ',
        decimalDigits: 1,
      ),
    );
    return format.format(value);
  }

  /// Parses user input like "1,200", "1200.50", "PKR 950" into minor
  /// units. Returns null when the input is not a valid positive amount.
  static int? parseToMinor(String input) {
    final cleaned = input
        .replaceAll(_nonNumeric, '')
        .replaceAll(_extraDots, '');
    if (cleaned.isEmpty) return null;
    final value = double.tryParse(cleaned);
    if (value == null || value <= 0) return null;
    return (value * 100).round();
  }

  /// Editable text for an amount field, e.g. 120050 -> "1200.50".
  static String toInputText(int minor) {
    final value = minor / 100;
    return minor % 100 == 0
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
  }
}

// Phase 17 language audit: dates follow the selected language.
// Western digits always (Pakistani fintech convention); month and
// weekday names localize. Manual tables avoid intl locale-data
// initialization failures for ur_PK.
const List<String> _monthsEn = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const List<String> _monthsUr = [
  'جنوری',
  'فروری',
  'مارچ',
  'اپریل',
  'مئی',
  'جون',
  'جولائی',
  'اگست',
  'ستمبر',
  'اکتوبر',
  'نومبر',
  'دسمبر',
];
const List<String> _weekdaysEn = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const List<String> _weekdaysRoman = [
  'Peer',
  'Mangal',
  'Budh',
  'Jumerat',
  'Juma',
  'Hafta',
  'Itwaar',
];
const List<String> _weekdaysUr = [
  'پیر',
  'منگل',
  'بدھ',
  'جمعرات',
  'جمعہ',
  'ہفتہ',
  'اتوار',
];

String monthName(int month) =>
    (currentAppLanguage == 'ur' ? _monthsUr : _monthsEn)[month - 1];

String weekdayName(int weekday) => switch (currentAppLanguage) {
  'ur' => _weekdaysUr[weekday - 1],
  'roman' => _weekdaysRoman[weekday - 1],
  _ => _weekdaysEn[weekday - 1],
};

String formatDate(DateTime date) =>
    '${date.day} ${monthName(date.month)} ${date.year}';

String formatDayLabel(DateTime date, DateTime now) {
  final day = DateTime(date.year, date.month, date.day);
  final today = DateTime(now.year, now.month, now.day);
  if (day == today) return tr('Today');
  if (day == today.subtract(const Duration(days: 1))) {
    return tr('Yesterday');
  }
  return '${weekdayName(date.weekday)}, ${date.day} ${monthName(date.month)}';
}
