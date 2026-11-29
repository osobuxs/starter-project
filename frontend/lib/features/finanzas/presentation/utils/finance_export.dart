import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:news_app_clean_architecture/features/finanzas/data/services/finance_excel_exporter.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_category.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_wallet.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_summary_calculator.dart';

const _xlsxMimeType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/// Writes the summary as `.xlsx` in the temporary folder and opens the
/// system share sheet (save to files, WhatsApp, mail…).
Future<void> shareFinanceSummaryAsExcel({
  required FinanceSummary summary,
  required List<FinanceCategory> categories,
  required List<FinanceWallet> wallets,
}) async {
  final bytes = FinanceExcelExporter.build(
    summary: summary,
    categories: categories,
    wallets: wallets,
  );
  final directory = await getTemporaryDirectory();
  final fileName = FinanceExcelExporter.fileNameFor(summary.period);
  final file = File('${directory.path}/$fileName');
  await file.writeAsBytes(bytes, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: _xlsxMimeType, name: fileName)],
      subject: 'Finanzas · ${summary.period.label}',
    ),
  );
}
