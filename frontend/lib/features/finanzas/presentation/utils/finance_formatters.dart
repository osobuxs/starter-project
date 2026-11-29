import 'package:flutter/services.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_money.dart';

/// Formats the amount field while typing: digits only, thousands added by
/// itself, one comma with at most two decimals. The cursor stays at the end.
class FinanceAmountInputFormatter extends TextInputFormatter {
  const FinanceAmountInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Some keyboards only offer "." as decimal key: treat a trailing dot as
    // the comma.
    var raw = newValue.text;
    if (raw.length == oldValue.text.length + 1 &&
        raw.endsWith('.') &&
        !oldValue.text.contains(',')) {
      raw = '${raw.substring(0, raw.length - 1)},';
    }
    final normalized = FinanceMoney.normalizeInput(raw);
    if (FinanceMoney.parseInput(normalized) case final cents?
        when cents > FinanceMoney.maxCents) {
      return oldValue;
    }
    return TextEditingValue(
      text: normalized,
      selection: TextSelection.collapsed(offset: normalized.length),
    );
  }
}

String _two(int value) => value.toString().padLeft(2, '0');

/// `29/11/2026`
String formatFinanceDate(DateTime date) =>
    '${_two(date.day)}/${_two(date.month)}/${date.year}';

/// `14:05`
String formatFinanceTime(DateTime date) =>
    '${_two(date.hour)}:${_two(date.minute)}';

/// `29/11/2026 14:05`
String formatFinanceDateTime(DateTime date) =>
    '${formatFinanceDate(date)} ${formatFinanceTime(date)}';

/// `+12 %`, `-3,5 %`; null variation means there is nothing to compare.
String formatFinanceVariation(double? variation) {
  if (variation == null) return 'sin datos previos';
  final percent = variation * 100;
  final rounded = percent.abs() >= 10
      ? percent.round().toString()
      : percent.toStringAsFixed(1).replaceAll('.', ',');
  final sign = percent > 0 ? '+' : '';
  return '$sign$rounded %';
}

/// `45,3 %`
String formatFinancePercent(double percent) =>
    '${percent.toStringAsFixed(1).replaceAll('.', ',')} %';
