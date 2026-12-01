import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_money.dart';

void main() {
  group('format', () {
    test('always shows two decimals and groups thousands', () {
      expect(FinanceMoney.format(0), r'$ 0,00');
      expect(FinanceMoney.format(5), r'$ 0,05');
      expect(FinanceMoney.format(150000), r'$ 1.500,00');
      expect(FinanceMoney.format(123456), r'$ 1.234,56');
      expect(FinanceMoney.format(99999999999), r'$ 999.999.999,99');
    });

    test('prefixes negative amounts with a minus', () {
      expect(FinanceMoney.format(-123456), r'-$ 1.234,56');
    });
  });

  group('normalizeInput', () {
    test('adds the thousands separators by itself', () {
      expect(FinanceMoney.normalizeInput('1500'), '1.500');
      expect(FinanceMoney.normalizeInput('1234567'), '1.234.567');
    });

    test('ignores dots typed by the user', () {
      expect(FinanceMoney.normalizeInput('1.2.3.4'), '1.234');
    });

    test('keeps one comma and at most two decimals', () {
      expect(FinanceMoney.normalizeInput('1234,5'), '1.234,5');
      expect(FinanceMoney.normalizeInput('1234,567'), '1.234,56');
      expect(FinanceMoney.normalizeInput('12,3,4'), '12,34');
      expect(FinanceMoney.normalizeInput(',5'), '0,5');
    });

    test('drops leading zeros and anything that is not a digit', () {
      expect(FinanceMoney.normalizeInput('0012'), '12');
      expect(FinanceMoney.normalizeInput('-50'), '50');
      expect(FinanceMoney.normalizeInput('abc'), '');
      expect(FinanceMoney.normalizeInput('0'), '0');
    });
  });

  group('completeInput', () {
    test('pads to two decimals', () {
      expect(FinanceMoney.completeInput('1.500'), '1.500,00');
      expect(FinanceMoney.completeInput('1.500,5'), '1.500,50');
      expect(FinanceMoney.completeInput('1.500,'), '1.500,00');
      expect(FinanceMoney.completeInput(''), '');
    });
  });

  group('parseInput', () {
    test('returns cents', () {
      expect(FinanceMoney.parseInput('1500'), 150000);
      expect(FinanceMoney.parseInput('1.234,56'), 123456);
      expect(FinanceMoney.parseInput('1234,5'), 123450);
      expect(FinanceMoney.parseInput('0,01'), 1);
      expect(FinanceMoney.parseInput('0'), 0);
    });

    test('returns null without digits', () {
      expect(FinanceMoney.parseInput(''), isNull);
      expect(FinanceMoney.parseInput(','), 0);
      expect(FinanceMoney.parseInput('abc'), isNull);
    });

    test('round-trips with toInput', () {
      expect(FinanceMoney.toInput(123456), '1.234,56');
      expect(
        FinanceMoney.parseInput(FinanceMoney.toInput(98765432101)),
        98765432101,
      );
    });
  });

  test('sums of cents stay exact', () {
    final parts = List.filled(10, FinanceMoney.parseInput('0,10')!);
    expect(parts.fold(0, (a, b) => a + b), 100);
    expect(FinanceMoney.format(parts.fold(0, (a, b) => a + b)), r'$ 1,00');
  });
}
