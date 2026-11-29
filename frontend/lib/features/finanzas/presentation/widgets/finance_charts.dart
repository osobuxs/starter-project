import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_money.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_summary_calculator.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/utils/finance_formatters.dart';

enum FinanceChartKind { pie, bar }

/// Per-category chart (pie or bar) with a legend. Each category keeps its
/// color.
class FinanceCategoryChart extends StatelessWidget {
  final List<FinanceCategoryShare> shares;
  final FinanceChartKind kind;

  const FinanceCategoryChart({
    super.key,
    required this.shares,
    required this.kind,
  });

  @override
  Widget build(BuildContext context) {
    final visible = shares.where((s) => s.amountCents > 0).toList();
    if (visible.isEmpty) {
      return const SizedBox(
        height: 120,
        child: Center(
          child: Text('No hay montos para graficar en este período.'),
        ),
      );
    }
    return Column(
      children: [
        SizedBox(
          height: 220,
          child: kind == FinanceChartKind.pie
              ? _pie(visible)
              : _bar(context, visible),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (final share in visible)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 6,
                    backgroundColor: Color(share.colorValue),
                  ),
                  const SizedBox(width: 4),
                  Text('${share.name} ${formatFinancePercent(share.percent)}'),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _pie(List<FinanceCategoryShare> visible) {
    return PieChart(
      PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 42,
        sections: [
          for (final share in visible)
            PieChartSectionData(
              value: share.amountCents.toDouble(),
              color: Color(share.colorValue),
              radius: 62,
              title: share.percent >= 6
                  ? formatFinancePercent(share.percent)
                  : '',
              titleStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }

  Widget _bar(BuildContext context, List<FinanceCategoryShare> visible) {
    final maxY = visible
        .map((s) => s.amountCents / 100)
        .reduce((a, b) => a > b ? a : b);
    return BarChart(
      BarChartData(
        maxY: maxY * 1.15,
        alignment: BarChartAlignment.spaceAround,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, _, rod, _) => BarTooltipItem(
              '${visible[group.x].name}\n'
              '${FinanceMoney.format((rod.toY * 100).round())}',
              const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= visible.length) {
                  return const SizedBox.shrink();
                }
                final name = visible[index].name;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    name.length > 8 ? '${name.substring(0, 7)}…' : name,
                    style: const TextStyle(fontSize: 11),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < visible.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: visible[i].amountCents / 100,
                  color: Color(visible[i].colorValue),
                  width: 18,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
