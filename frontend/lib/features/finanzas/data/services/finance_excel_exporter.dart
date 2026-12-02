import 'package:excel/excel.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_category.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_period.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_wallet.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_summary_calculator.dart';

/// Builds the `.xlsx` of what the Resumen tab shows: a "Movimientos" sheet,
/// a "Resumen" sheet and, with a comparison, a "Comparación" sheet.
/// Amounts are numeric cells (pesos with two decimals) so they can be summed
/// in Excel.
class FinanceExcelExporter {
  const FinanceExcelExporter._();

  static const movementsSheet = 'Movimientos';
  static const summarySheet = 'Resumen';
  static const comparisonSheet = 'Comparación';

  static final _moneyStyle = CellStyle(numberFormat: NumFormat.standard_4);
  static final _headerStyle = CellStyle(bold: true);

  static String fileNameFor(FinancePeriod period) {
    final slug = period.label
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9ñáéíóú]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return 'finanzas_$slug.xlsx';
  }

  static List<int> build({
    required FinanceSummary summary,
    required List<FinanceCategory> categories,
    required List<FinanceWallet> wallets,
  }) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet()!;
    excel.rename(defaultSheet, movementsSheet);

    _writeMovements(excel[movementsSheet], summary, categories, wallets);
    _writeSummary(excel[summarySheet], summary);
    if (summary.comparedPeriod != null && summary.comparedTotals != null) {
      _writeComparison(excel[comparisonSheet], summary);
    }
    excel.setDefaultSheet(movementsSheet);
    return excel.encode()!;
  }

  static TextCellValue _text(String value) => TextCellValue(value);

  static DoubleCellValue _money(int cents) => DoubleCellValue(cents / 100);

  static String _two(int value) => value.toString().padLeft(2, '0');

  static void _header(Sheet sheet, List<String> titles) {
    sheet.appendRow(titles.map(_text).toList());
    final row = sheet.maxRows - 1;
    for (var col = 0; col < titles.length; col++) {
      sheet
              .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row))
              .cellStyle =
          _headerStyle;
    }
  }

  static void _styleMoney(Sheet sheet, List<int> columns) {
    final row = sheet.maxRows - 1;
    for (final col in columns) {
      sheet
              .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row))
              .cellStyle =
          _moneyStyle;
    }
  }

  static void _writeMovements(
    Sheet sheet,
    FinanceSummary summary,
    List<FinanceCategory> categories,
    List<FinanceWallet> wallets,
  ) {
    final categoryNames = {for (final c in categories) c.id: c.name};
    final walletNames = {for (final w in wallets) w.id: w.name};
    _header(sheet, [
      'Fecha',
      'Hora',
      'Tipo',
      'Categoría',
      'Descripción',
      'Monto',
      'Medio de pago',
      'Billetera',
      'Destinatario',
      'Comprobante',
      'Reintegrado',
      'Neto',
    ]);
    for (final m in summary.movements) {
      final at = m.occurredAt;
      final method = m.paymentMethod;
      final usesWallet = method?.usesWallet ?? false;
      sheet.appendRow([
        _text('${_two(at.day)}/${_two(at.month)}/${at.year}'),
        _text('${_two(at.hour)}:${_two(at.minute)}'),
        _text(m.isExpense ? 'Egreso' : 'Ingreso'),
        _text(categoryNames[m.categoryId] ?? uncategorizedLabel),
        _text(m.description),
        _money(m.amountCents),
        _text(m.isExpense ? (method ?? FinancePaymentMethod.cash).label : ''),
        _text(
          usesWallet ? (walletNames[m.walletId] ?? deletedWalletLabel) : '',
        ),
        _text(m.recipient ?? ''),
        _text(m.hasReceipt ? 'Sí' : 'No'),
        _money(m.reimbursedCents),
        _money(m.netCents),
      ]);
      _styleMoney(sheet, [5, 10, 11]);
    }
  }

  static void _writeSummary(Sheet sheet, FinanceSummary summary) {
    sheet.appendRow([_text('Período'), _text(summary.period.label)]);
    sheet.appendRow([_text('Ingresos'), _money(summary.totals.incomeCents)]);
    _styleMoney(sheet, [1]);
    sheet.appendRow([_text('Egresos'), _money(summary.totals.expenseCents)]);
    _styleMoney(sheet, [1]);
    sheet.appendRow([_text('Balance'), _money(summary.totals.balanceCents)]);
    _styleMoney(sheet, [1]);

    for (final type in FinanceMovementType.values) {
      sheet.appendRow([]);
      _header(sheet, [
        type == FinanceMovementType.expense
            ? 'Egresos por categoría'
            : 'Ingresos por categoría',
        'Monto',
        '%',
      ]);
      for (final share in summary.byCategory(type)) {
        sheet.appendRow([
          _text(share.name),
          _money(share.amountCents),
          DoubleCellValue(double.parse(share.percent.toStringAsFixed(2))),
        ]);
        _styleMoney(sheet, [1]);
      }
    }

    sheet.appendRow([]);
    _header(sheet, ['Gastos por medio de pago', 'Monto']);
    for (final (method, cents) in [
      (FinancePaymentMethod.cash, summary.cashCents),
      (FinancePaymentMethod.transfer, summary.transferCents),
      (FinancePaymentMethod.debit, summary.debitCents),
    ]) {
      sheet.appendRow([_text(method.label), _money(cents)]);
      _styleMoney(sheet, [1]);
    }
    if (summary.byWallet.isNotEmpty) {
      sheet.appendRow([]);
      _header(sheet, ['Transferencias y débito por billetera', 'Monto']);
    }
    for (final wallet in summary.byWallet) {
      sheet.appendRow([_text('  ${wallet.name}'), _money(wallet.amountCents)]);
      _styleMoney(sheet, [1]);
    }
  }

  static void _writeComparison(Sheet sheet, FinanceSummary summary) {
    final compared = summary.comparedTotals!;
    _header(sheet, [
      '',
      summary.period.label,
      summary.comparedPeriod!.label,
      'Diferencia',
    ]);
    void row(String label, int current, int previous) {
      sheet.appendRow([
        _text(label),
        _money(current),
        _money(previous),
        _money(current - previous),
      ]);
      _styleMoney(sheet, [1, 2, 3]);
    }

    row('Ingresos', summary.totals.incomeCents, compared.incomeCents);
    row('Egresos', summary.totals.expenseCents, compared.expenseCents);
    row('Balance', summary.totals.balanceCents, compared.balanceCents);

    for (final type in FinanceMovementType.values) {
      sheet.appendRow([]);
      _header(sheet, [
        type == FinanceMovementType.expense ? 'Egresos' : 'Ingresos',
        summary.period.label,
        summary.comparedPeriod!.label,
        'Diferencia',
      ]);
      for (final share in summary.byCategory(type)) {
        row(share.name, share.amountCents, share.comparedCents ?? 0);
      }
    }
  }
}
