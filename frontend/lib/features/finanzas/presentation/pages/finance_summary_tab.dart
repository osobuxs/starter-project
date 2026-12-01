import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:news_app_clean_architecture/core/widgets/app_feedback.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_period.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_money.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_summary_calculator.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_cubit.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_state.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/utils/finance_export.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/utils/finance_formatters.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/utils/finance_palette.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/widgets/finance_charts.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/widgets/finance_period_selector.dart';

enum FinanceCompareMode { previous, custom, none }

/// Shares the summary as Excel. Replaceable in tests.
typedef FinanceSummaryExporter =
    Future<void> Function(FinanceSummary summary, FinanzasState state);

Future<void> _defaultExport(FinanceSummary summary, FinanzasState state) =>
    shareFinanceSummaryAsExcel(
      summary: summary,
      categories: state.categories,
      wallets: state.wallets,
    );

/// Resumen: totals, balance, comparison, charts, per-category table, spend by
/// payment method and Excel export. Defaults to the current month.
class FinanceSummaryTab extends StatefulWidget {
  final DateTime Function() now;
  final FinanceSummaryExporter exporter;

  const FinanceSummaryTab({
    super.key,
    this.now = DateTime.now,
    this.exporter = _defaultExport,
  });

  @override
  State<FinanceSummaryTab> createState() => _FinanceSummaryTabState();
}

class _FinanceSummaryTabState extends State<FinanceSummaryTab> {
  late FinancePeriod _period = FinancePeriod.currentMonth(widget.now());
  FinanceCompareMode _compareMode = FinanceCompareMode.previous;
  FinancePeriod? _customCompared;
  FinanceChartKind _chartKind = FinanceChartKind.pie;
  FinanceMovementType _chartType = FinanceMovementType.expense;
  bool _exporting = false;

  FinancePeriod? get _comparedPeriod {
    if (_period is GlobalPeriod) return null;
    switch (_compareMode) {
      case FinanceCompareMode.previous:
        return _period.previous;
      case FinanceCompareMode.custom:
        final custom = _customCompared;
        return custom != null && custom.kind == _period.kind ? custom : null;
      case FinanceCompareMode.none:
        return null;
    }
  }

  Future<void> _chooseComparedPeriod() async {
    final picked = await pickFinancePeriod(
      context,
      _period.kind,
      current: _customCompared ?? _period.previous,
      now: widget.now(),
    );
    if (picked != null) {
      setState(() {
        _customCompared = picked;
        _compareMode = FinanceCompareMode.custom;
      });
    }
  }

  Future<void> _export(FinanceSummary summary, FinanzasState state) async {
    setState(() => _exporting = true);
    try {
      await widget.exporter(summary, state);
    } on Exception {
      if (mounted) {
        showAppSnackBar(
          context,
          message: 'No se pudo exportar el Excel.',
          variant: AppSnackBarVariant.error,
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FinanzasCubit, FinanzasState>(
      builder: (context, state) {
        final summary = FinanceSummaryCalculator.compute(
          movements: state.movements,
          categories: state.categories,
          wallets: state.wallets,
          period: _period,
          comparedPeriod: _comparedPeriod,
        );
        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
          children: [
            FinancePeriodSelector(
              period: _period,
              now: widget.now,
              onChanged: (period) => setState(() {
                if (period.kind != _period.kind) _customCompared = null;
                if (_compareMode == FinanceCompareMode.custom &&
                    _customCompared == null) {
                  _compareMode = FinanceCompareMode.previous;
                }
                _period = period;
              }),
            ),
            if (_period is! GlobalPeriod) _comparisonSelector(summary),
            const SizedBox(height: 8),
            _totalsCards(summary),
            const SizedBox(height: 16),
            _chartCard(summary),
            const SizedBox(height: 16),
            _categoryTable(summary),
            const SizedBox(height: 16),
            _paymentCard(summary),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              key: const Key('finance_export'),
              onPressed: _exporting || summary.movements.isEmpty
                  ? null
                  : () => _export(summary, state),
              icon: _exporting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.table_view_outlined),
              label: const Text('Exportar a Excel'),
            ),
          ],
        );
      },
    );
  }

  Widget _comparisonSelector(FinanceSummary summary) {
    final compared = summary.comparedPeriod;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('Comparar con:'),
          ChoiceChip(
            label: const Text('Anterior'),
            selected: _compareMode == FinanceCompareMode.previous,
            onSelected: (_) =>
                setState(() => _compareMode = FinanceCompareMode.previous),
          ),
          ChoiceChip(
            label: Text(
              _compareMode == FinanceCompareMode.custom && compared != null
                  ? compared.label
                  : 'Elegir…',
            ),
            selected: _compareMode == FinanceCompareMode.custom,
            onSelected: (_) => _chooseComparedPeriod(),
          ),
          ChoiceChip(
            label: const Text('Ninguno'),
            selected: _compareMode == FinanceCompareMode.none,
            onSelected: (_) =>
                setState(() => _compareMode = FinanceCompareMode.none),
          ),
          if (_compareMode == FinanceCompareMode.previous && compared != null)
            Text(compared.label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _totalsCards(FinanceSummary summary) {
    final compared = summary.comparedTotals;
    Widget card(String title, int cents, int? previous, Color color, Key key) {
      return Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    FinanceMoney.format(cents),
                    key: key,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
                if (previous != null)
                  Text(
                    formatFinanceVariation(
                      FinanceSummaryCalculator.variation(cents, previous),
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
        ),
      );
    }

    final balance = summary.totals.balanceCents;
    return Column(
      children: [
        Row(
          children: [
            card(
              'Ingresos',
              summary.totals.incomeCents,
              compared?.incomeCents,
              financeIncomeColor,
              const Key('finance_total_income'),
            ),
            card(
              'Egresos',
              summary.totals.expenseCents,
              compared?.expenseCents,
              financeExpenseColor,
              const Key('finance_total_expense'),
            ),
          ],
        ),
        Row(
          children: [
            card(
              'Balance',
              balance,
              compared?.balanceCents,
              balance >= 0 ? financeIncomeColor : financeExpenseColor,
              const Key('finance_balance'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _chartCard(FinanceSummary summary) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 8,
              children: [
                SegmentedButton<FinanceMovementType>(
                  segments: const [
                    ButtonSegment(
                      value: FinanceMovementType.expense,
                      label: Text('Egresos'),
                    ),
                    ButtonSegment(
                      value: FinanceMovementType.income,
                      label: Text('Ingresos'),
                    ),
                  ],
                  selected: {_chartType},
                  onSelectionChanged: (s) =>
                      setState(() => _chartType = s.first),
                ),
                SegmentedButton<FinanceChartKind>(
                  segments: const [
                    ButtonSegment(
                      value: FinanceChartKind.pie,
                      icon: Icon(Icons.pie_chart_outline),
                      tooltip: 'Torta',
                    ),
                    ButtonSegment(
                      value: FinanceChartKind.bar,
                      icon: Icon(Icons.bar_chart),
                      tooltip: 'Barras',
                    ),
                  ],
                  selected: {_chartKind},
                  onSelectionChanged: (s) =>
                      setState(() => _chartKind = s.first),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FinanceCategoryChart(
              shares: summary.byCategory(_chartType),
              kind: _chartKind,
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryTable(FinanceSummary summary) {
    final shares = summary.byCategory(_chartType);
    final hasComparison = summary.comparedPeriod != null;
    final title = _chartType == FinanceMovementType.expense
        ? 'Egresos por categoría'
        : 'Ingresos por categoría';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            if (shares.isEmpty)
              const Text('Sin movimientos en este período.')
            else
              for (final share in shares)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 6,
                        backgroundColor: Color(share.colorValue),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(share.name, overflow: TextOverflow.ellipsis),
                            if (hasComparison)
                              Text(
                                'Antes: ${FinanceMoney.format(share.comparedCents ?? 0)}'
                                ' · ${_difference(share.differenceCents ?? 0)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            FinanceMoney.format(share.amountCents),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            formatFinancePercent(share.percent),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }

  String _difference(int cents) {
    if (cents == 0) return 'sin cambios';
    return cents > 0
        ? '+${FinanceMoney.format(cents)}'
        : FinanceMoney.format(cents);
  }

  Widget _paymentCard(FinanceSummary summary) {
    Widget row(String label, int cents, {bool indent = false}) => Padding(
      padding: EdgeInsets.only(left: indent ? 16 : 0, top: 4, bottom: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            FinanceMoney.format(cents),
            style: TextStyle(
              fontWeight: indent ? FontWeight.w500 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Gastos por medio de pago',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            row(FinancePaymentMethod.cash.label, summary.cashCents),
            row(FinancePaymentMethod.transfer.label, summary.transferCents),
            row(FinancePaymentMethod.debit.label, summary.debitCents),
            if (summary.byWallet.isNotEmpty) ...[
              const Divider(),
              Text(
                'Transferencias y débito por billetera',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              for (final wallet in summary.byWallet)
                row(wallet.name, wallet.amountCents, indent: true),
            ],
          ],
        ),
      ),
    );
  }
}
