import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/features/finanzas/data/services/finance_excel_exporter.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_category.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_movement.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_period.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_wallet.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_summary_calculator.dart';

void main() {
  final at = DateTime(2026, 11, 20, 9, 5);
  final categories = [
    FinanceCategory(
      id: 'c1',
      name: 'Kiosco',
      type: FinanceMovementType.expense,
      colorValue: 0xFF2196F3,
      createdAt: at,
    ),
  ];
  final wallets = [
    FinanceWallet(id: 'w1', name: 'Mercado Pago', createdAt: at),
  ];
  final movements = [
    FinanceMovement(
      id: 'm1',
      type: FinanceMovementType.expense,
      amountCents: 123456,
      categoryId: 'c1',
      description: 'Puchos',
      occurredAt: at,
      createdAt: at,
      updatedAt: at,
      paymentMethod: FinancePaymentMethod.transfer,
      walletId: 'w1',
      recipient: 'Kiosco Pepe',
    ),
    FinanceMovement(
      id: 'm2',
      type: FinanceMovementType.expense,
      amountCents: 50000,
      categoryId: 'c1',
      description: 'Octubre',
      occurredAt: DateTime(2026, 10, 3),
      createdAt: at,
      updatedAt: at,
      paymentMethod: FinancePaymentMethod.cash,
    ),
  ];

  Excel decode({FinancePeriod? compared}) {
    final summary = FinanceSummaryCalculator.compute(
      movements: movements,
      categories: categories,
      wallets: wallets,
      period: const MonthPeriod(2026, 11),
      comparedPeriod: compared,
    );
    final bytes = FinanceExcelExporter.build(
      summary: summary,
      categories: categories,
      wallets: wallets,
    );
    return Excel.decodeBytes(bytes);
  }

  test('writes the movements of the period with numeric amounts', () {
    final excel = decode();
    expect(excel.tables.keys, containsAll(['Movimientos', 'Resumen']));
    expect(excel.tables.keys, isNot(contains('Comparación')));

    final rows = excel.tables['Movimientos']!.rows;
    expect(rows, hasLength(2)); // header + one November movement
    final row = rows[1].map((cell) => cell?.value).toList();
    expect(row[0].toString(), '20/11/2026');
    expect(row[1].toString(), '09:05');
    expect(row[3].toString(), 'Kiosco');
    expect((row[5] as DoubleCellValue).value, 1234.56);
    expect(row[6].toString(), 'Transferencia');
    expect(row[7].toString(), 'Mercado Pago');
    expect(row[8].toString(), 'Kiosco Pepe');
  });

  test('adds the comparison sheet when there is a compared period', () {
    final excel = decode(compared: const MonthPeriod(2026, 10));
    final rows = excel.tables['Comparación']!.rows;
    final expenses = rows[2].map((cell) => cell?.value).toList();
    expect(expenses[0].toString(), 'Egresos');
    expect((expenses[1] as DoubleCellValue).value, 1234.56);
    expect(num.parse(expenses[2].toString()), 500);
  });

  test('file name comes from the period label', () {
    expect(
      FinanceExcelExporter.fileNameFor(const MonthPeriod(2026, 11)),
      'finanzas_noviembre_2026.xlsx',
    );
  });
}
