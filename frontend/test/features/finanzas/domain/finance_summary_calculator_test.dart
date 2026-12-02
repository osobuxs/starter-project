import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_category.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_movement.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_period.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_wallet.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_summary_calculator.dart';

final _created = DateTime(2026);

FinanceCategory _category(String id, String name, FinanceMovementType type) =>
    FinanceCategory(
      id: id,
      name: name,
      type: type,
      colorValue: 0xFF000000 + id.hashCode % 0xFFFFFF,
      createdAt: _created,
    );

FinanceMovement _move(
  String id,
  FinanceMovementType type,
  int cents,
  String categoryId,
  DateTime at, {
  FinancePaymentMethod? method,
  String? walletId,
}) => FinanceMovement(
  id: id,
  type: type,
  amountCents: cents,
  categoryId: categoryId,
  description: id,
  occurredAt: at,
  createdAt: at,
  updatedAt: at,
  paymentMethod: type == FinanceMovementType.expense
      ? (method ?? FinancePaymentMethod.cash)
      : null,
  walletId: walletId,
);

const _in = FinanceMovementType.income;
const _out = FinanceMovementType.expense;

void main() {
  final categories = [
    _category('sueldo', 'Sueldo', _in),
    _category('alquiler', 'Alquiler', _out),
    _category('kiosco', 'Kiosco', _out),
  ];
  final wallets = [
    FinanceWallet(id: 'mp', name: 'Mercado Pago', createdAt: _created),
  ];

  final movements = [
    // November 2026
    _move('n1', _in, 100000000, 'sueldo', DateTime(2026, 11, 1, 9)),
    _move(
      'n2',
      _out,
      30000000,
      'alquiler',
      DateTime(2026, 11, 5),
      method: FinancePaymentMethod.transfer,
      walletId: 'mp',
    ),
    _move('n3', _out, 10050, 'kiosco', DateTime(2026, 11, 20)),
    _move(
      'n4',
      _out,
      9950,
      'borrada',
      DateTime(2026, 11, 21),
      method: FinancePaymentMethod.transfer,
      walletId: 'eliminada',
    ),
    // October 2026
    _move('o1', _in, 80000000, 'sueldo', DateTime(2026, 10, 1)),
    _move('o2', _out, 25000000, 'alquiler', DateTime(2026, 10, 5)),
  ];

  test('filter keeps the period and type, newest first', () {
    final result = FinanceSummaryCalculator.filter(
      movements,
      period: const MonthPeriod(2026, 11),
      type: _out,
    );
    expect(result.map((m) => m.id), ['n4', 'n3', 'n2']);
  });

  test('variation is null when the previous value is 0', () {
    expect(FinanceSummaryCalculator.variation(150, 100), closeTo(0.5, 1e-9));
    expect(FinanceSummaryCalculator.variation(50, 100), closeTo(-0.5, 1e-9));
    expect(FinanceSummaryCalculator.variation(50, 0), isNull);
  });

  group('compute', () {
    final summary = FinanceSummaryCalculator.compute(
      movements: movements,
      categories: categories,
      wallets: wallets,
      period: const MonthPeriod(2026, 11),
      comparedPeriod: const MonthPeriod(2026, 10),
    );

    test('totals and balance are exact', () {
      expect(summary.totals.incomeCents, 100000000);
      expect(summary.totals.expenseCents, 30020000);
      expect(summary.totals.balanceCents, 69980000);
      expect(summary.comparedTotals!.incomeCents, 80000000);
      expect(summary.comparedTotals!.expenseCents, 25000000);
    });

    test('groups deleted categories as "Sin categoría"', () {
      final names = summary.expenseByCategory.map((s) => s.name).toList();
      expect(names, ['Alquiler', 'Kiosco', uncategorizedLabel]);
      final uncategorized = summary.expenseByCategory.last;
      expect(uncategorized.categoryId, isNull);
      expect(uncategorized.colorValue, uncategorizedColorValue);
    });

    test('percentages add up to 100 and include the compared amount', () {
      final total = summary.expenseByCategory.fold<double>(
        0,
        (a, s) => a + s.percent,
      );
      expect(total, closeTo(100, 1e-9));
      final rent = summary.expenseByCategory.first;
      expect(rent.comparedCents, 25000000);
      expect(rent.differenceCents, 5000000);
      final kiosk = summary.expenseByCategory[1];
      expect(kiosk.comparedCents, 0);
    });

    test('splits expenses by payment method and wallet', () {
      expect(summary.cashCents, 10050);
      expect(summary.transferCents, 30009950);
      expect(summary.debitCents, 0);
      expect(summary.byWallet.map((w) => w.name), [
        'Mercado Pago',
        deletedWalletLabel,
      ]);
    });
  });

  test('a category with no amount in the current period still shows', () {
    final summary = FinanceSummaryCalculator.compute(
      movements: movements,
      categories: categories,
      wallets: wallets,
      period: const MonthPeriod(2026, 12),
      comparedPeriod: const MonthPeriod(2026, 11),
    );
    final rent = summary.expenseByCategory.firstWhere(
      (s) => s.categoryId == 'alquiler',
    );
    expect(rent.amountCents, 0);
    expect(rent.percent, 0);
    expect(rent.differenceCents, -30000000);
  });

  test('without comparison the compared fields are null', () {
    final summary = FinanceSummaryCalculator.compute(
      movements: movements,
      categories: categories,
      wallets: wallets,
      period: const GlobalPeriod(),
    );
    expect(summary.comparedTotals, isNull);
    expect(summary.expenseByCategory.first.comparedCents, isNull);
    expect(summary.totals.incomeCents, 180000000);
  });

  test('debit counts apart and joins transfers in the per-wallet split', () {
    final summary = FinanceSummaryCalculator.compute(
      movements: [
        _move(
          't',
          _out,
          1000,
          'kiosco',
          DateTime(2026, 11, 1),
          method: FinancePaymentMethod.transfer,
          walletId: 'mp',
        ),
        _move(
          'd',
          _out,
          250,
          'kiosco',
          DateTime(2026, 11, 2),
          method: FinancePaymentMethod.debit,
          walletId: 'mp',
        ),
        _move('c', _out, 100, 'kiosco', DateTime(2026, 11, 3)),
      ],
      categories: categories,
      wallets: wallets,
      period: const MonthPeriod(2026, 11),
    );
    expect(summary.cashCents, 100);
    expect(summary.transferCents, 1000);
    expect(summary.debitCents, 250);
    expect(summary.byWallet.single.name, 'Mercado Pago');
    expect(summary.byWallet.single.amountCents, 1250);
  });

  test('expenses count only what was spent after reimbursements', () {
    final shared = FinanceMovement(
      id: 'asado',
      type: _out,
      amountCents: 10000000,
      categoryId: 'kiosco',
      description: 'Asado',
      occurredAt: DateTime(2026, 11, 5),
      createdAt: DateTime(2026, 11, 5),
      updatedAt: DateTime(2026, 11, 5),
      paymentMethod: FinancePaymentMethod.transfer,
      walletId: 'mp',
      reimbursements: const [
        FinanceReimbursement(person: 'Ana', amountCents: 2500000),
        FinanceReimbursement(person: 'Beto', amountCents: 2500000),
        FinanceReimbursement(person: 'Caro', amountCents: 2500000),
      ],
    );
    expect(shared.netCents, 2500000);

    final summary = FinanceSummaryCalculator.compute(
      movements: [shared],
      categories: categories,
      wallets: wallets,
      period: const MonthPeriod(2026, 11),
    );
    expect(summary.totals.expenseCents, 2500000);
    expect(summary.transferCents, 2500000);
    expect(summary.byWallet.single.amountCents, 2500000);
    expect(summary.expenseByCategory.single.amountCents, 2500000);
    expect(FinanceSummaryCalculator.total([shared]), 2500000);
  });
}
