/// Money helpers for Argentine pesos. Amounts are always integer cents so
/// sums are exact.
class FinanceMoney {
  const FinanceMoney._();

  /// $ 999.999.999,99
  static const maxCents = 99999999999;

  /// Formats [cents] as `$ 1.234,56` (or `-$ 1.234,56`).
  static String format(int cents) {
    final negative = cents < 0;
    final abs = cents.abs();
    final pesos = abs ~/ 100;
    final centavos = (abs % 100).toString().padLeft(2, '0');
    return '${negative ? '-' : ''}\$ ${groupThousands(pesos.toString())},$centavos';
  }

  /// Inserts `.` every three digits: `1234567` → `1.234.567`.
  static String groupThousands(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) buffer.write('.');
    }
    return buffer.toString();
  }

  /// Normalizes what the user typed into the amount field: keeps digits and
  /// one comma, at most two decimals, drops leading zeros and groups the
  /// thousands. Dots typed by the user are ignored (they are added back).
  ///
  /// `1500` → `1.500`, `1234,5` → `1.234,5`, `0012` → `12`.
  static String normalizeInput(String raw) {
    final commaIndex = raw.indexOf(',');
    final integerRaw = commaIndex == -1 ? raw : raw.substring(0, commaIndex);
    var integerDigits = integerRaw.replaceAll(RegExp(r'[^0-9]'), '');
    integerDigits = integerDigits.replaceFirst(RegExp(r'^0+(?=\d)'), '');

    if (commaIndex == -1) {
      return integerDigits.isEmpty ? '' : groupThousands(integerDigits);
    }

    var decimals = raw
        .substring(commaIndex + 1)
        .replaceAll(RegExp(r'[^0-9]'), '');
    if (decimals.length > 2) decimals = decimals.substring(0, 2);
    final integerPart = integerDigits.isEmpty
        ? '0'
        : groupThousands(integerDigits);
    return '$integerPart,$decimals';
  }

  /// Completes a normalized input to two decimals: `1.500` → `1.500,00`.
  static String completeInput(String normalized) {
    if (normalized.isEmpty) return '';
    final commaIndex = normalized.indexOf(',');
    if (commaIndex == -1) return '$normalized,00';
    final decimals = normalized.substring(commaIndex + 1);
    return '${normalized.substring(0, commaIndex)},${decimals.padRight(2, '0')}';
  }

  /// Parses user input (`1.234,56`, `1234,5`, `1500`) to cents. Returns null
  /// when there are no digits.
  static int? parseInput(String input) {
    final normalized = normalizeInput(input);
    if (normalized.isEmpty) return null;
    final completed = completeInput(normalized);
    final digits = completed.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits);
  }

  /// Text for the amount field when editing [cents]: `1.234,56`.
  static String toInput(int cents) => format(cents).substring(2);
}
