import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_validators.dart';

void main() {
  test('financeNameKey ignores case, accents and extra spaces', () {
    expect(financeNameKey('  Kiósco  '), 'kiosco');
    expect(financeNameKey('Mercado   Pago'), 'mercado pago');
    expect(financeNameKey('Ñoquis'), 'noquis');
  });

  group('names and texts', () {
    test('require non blank text within the limit', () {
      expect(FinanceValidators.categoryName('   '), isNotNull);
      expect(FinanceValidators.categoryName('Alquiler'), isNull);
      expect(FinanceValidators.categoryName('a' * 41), isNotNull);
      expect(FinanceValidators.walletName('a' * 30), isNull);
      expect(FinanceValidators.walletName('a' * 31), isNotNull);
      expect(FinanceValidators.description(''), isNotNull);
      expect(FinanceValidators.description('a' * 120), isNull);
      expect(FinanceValidators.description('a' * 121), isNotNull);
    });

    test('recipient is optional but limited', () {
      expect(FinanceValidators.recipient(null), isNull);
      expect(FinanceValidators.recipient(''), isNull);
      expect(FinanceValidators.recipient('a' * 61), isNotNull);
    });
  });

  group('amount', () {
    test('rejects empty, zero and over the maximum', () {
      expect(FinanceValidators.amountInput(''), isNotNull);
      expect(FinanceValidators.amountInput('0'), isNotNull);
      expect(FinanceValidators.amountInput('0,00'), isNotNull);
      expect(FinanceValidators.amountInput('1.000.000.000'), isNotNull);
      expect(FinanceValidators.amountCents(-5), isNotNull);
    });

    test('accepts one cent up to the maximum', () {
      expect(FinanceValidators.amountInput('0,01'), isNull);
      expect(FinanceValidators.amountInput('999.999.999,99'), isNull);
    });
  });

  test('occurredAt rejects future dates and dates before 2000', () {
    final now = DateTime(2026, 11, 29, 12);
    expect(FinanceValidators.occurredAt(null, now), isNotNull);
    expect(
      FinanceValidators.occurredAt(DateTime(1999, 12, 31), now),
      isNotNull,
    );
    expect(
      FinanceValidators.occurredAt(DateTime(2026, 11, 29, 12, 1), now),
      isNotNull,
    );
    expect(
      FinanceValidators.occurredAt(DateTime(2026, 11, 29, 11), now),
      isNull,
    );
  });

  test('wallet is required for transfers and debit', () {
    expect(
      FinanceValidators.wallet(FinancePaymentMethod.debit, null),
      isNotNull,
    );
    expect(FinanceValidators.wallet(FinancePaymentMethod.debit, 'w1'), isNull);
    expect(FinancePaymentMethod.debit.usesWallet, isTrue);
    expect(FinancePaymentMethod.cash.usesWallet, isFalse);

    expect(FinanceValidators.wallet(FinancePaymentMethod.cash, null), isNull);
    expect(
      FinanceValidators.wallet(FinancePaymentMethod.transfer, null),
      isNotNull,
    );
    expect(
      FinanceValidators.wallet(FinancePaymentMethod.transfer, 'w1'),
      isNull,
    );
    expect(FinanceValidators.paymentMethod(null), isNotNull);
  });

  test(
    'isDuplicateName compares normalized names, skipping the edited item',
    () {
      final existing = [(id: 'a', name: 'Kiosco'), (id: 'b', name: 'Alquiler')];
      expect(FinanceValidators.isDuplicateName('kiósco ', existing), isTrue);
      expect(
        FinanceValidators.isDuplicateName('Kiosco', existing, ownId: 'a'),
        isFalse,
      );
      expect(FinanceValidators.isDuplicateName('Super', existing), isFalse);
    },
  );

  test(
    'reimbursements need a person and an amount, and fit the paid amount',
    () {
      expect(FinanceValidators.reimbursements(1000, const []), isNull);
      expect(
        FinanceValidators.reimbursements(1000, [
          (person: 'Ana', amountCents: 400),
        ]),
        isNull,
      );
      expect(
        FinanceValidators.reimbursements(1000, [
          (person: ' ', amountCents: 400),
        ]),
        isNotNull,
      );
      expect(
        FinanceValidators.reimbursements(1000, [
          (person: 'Ana', amountCents: null),
        ]),
        isNotNull,
      );
      expect(
        FinanceValidators.reimbursements(1000, [
          (person: 'Ana', amountCents: 600),
          (person: 'Beto', amountCents: 500),
        ]),
        'Lo que te devolvieron no puede superar lo que pagaste.',
      );
    },
  );
}
