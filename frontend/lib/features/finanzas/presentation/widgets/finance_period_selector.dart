import 'package:flutter/material.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_period.dart';

const _kindLabels = {
  FinancePeriodKind.month: 'Mes',
  FinancePeriodKind.week: 'Semana',
  FinancePeriodKind.range: 'Rango',
  FinancePeriodKind.global: 'Todo',
};

/// Asks the user for a period of [kind]: a day of the month, a day of the
/// week or a range of days. Returns null when cancelled.
Future<FinancePeriod?> pickFinancePeriod(
  BuildContext context,
  FinancePeriodKind kind, {
  FinancePeriod? current,
  DateTime? now,
}) async {
  final today = now ?? DateTime.now();
  final firstDate = DateTime(2000);
  final initial = current?.start ?? today;
  final safeInitial = initial.isAfter(today) ? today : initial;
  switch (kind) {
    case FinancePeriodKind.month:
      final picked = await showDatePicker(
        context: context,
        initialDate: safeInitial,
        firstDate: firstDate,
        lastDate: today,
        initialDatePickerMode: DatePickerMode.year,
        helpText: 'Elegí un día del mes',
      );
      return picked == null ? null : MonthPeriod(picked.year, picked.month);
    case FinancePeriodKind.week:
      final picked = await showDatePicker(
        context: context,
        initialDate: safeInitial,
        firstDate: firstDate,
        lastDate: today,
        helpText: 'Elegí un día de la semana',
      );
      return picked == null ? null : WeekPeriod.containing(picked);
    case FinancePeriodKind.range:
      final range = current is RangePeriod ? current : null;
      final picked = await showDateRangePicker(
        context: context,
        firstDate: firstDate,
        lastDate: today,
        initialDateRange: range == null
            ? null
            : DateTimeRange(
                start: range.firstDay,
                end: range.lastDay.isAfter(today) ? today : range.lastDay,
              ),
        helpText: 'Elegí el rango de días',
      );
      return picked == null ? null : RangePeriod(picked.start, picked.end);
    case FinancePeriodKind.global:
      return const GlobalPeriod();
  }
}

/// Period filter: kind chips plus previous / pick / next for the chosen kind.
class FinancePeriodSelector extends StatelessWidget {
  final FinancePeriod period;
  final ValueChanged<FinancePeriod> onChanged;
  final DateTime Function() now;

  const FinancePeriodSelector({
    super.key,
    required this.period,
    required this.onChanged,
    this.now = DateTime.now,
  });

  @override
  Widget build(BuildContext context) {
    final next = period.next;
    final canGoNext = next != null && !next.start!.isAfter(now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final kind in FinancePeriodKind.values)
              ChoiceChip(
                label: Text(_kindLabels[kind]!),
                selected: period.kind == kind,
                onSelected: (_) {
                  if (period.kind != kind) {
                    onChanged(defaultPeriodOf(kind, now()));
                  }
                },
              ),
          ],
        ),
        if (period.kind != FinancePeriodKind.global)
          Row(
            children: [
              IconButton(
                tooltip: 'Período anterior',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => onChanged(period.previous!),
              ),
              Expanded(
                child: TextButton.icon(
                  icon: const Icon(Icons.calendar_month, size: 18),
                  label: Text(
                    period.label,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onPressed: () async {
                    final picked = await pickFinancePeriod(
                      context,
                      period.kind,
                      current: period,
                      now: now(),
                    );
                    if (picked != null) onChanged(picked);
                  },
                ),
              ),
              IconButton(
                tooltip: 'Período siguiente',
                icon: const Icon(Icons.chevron_right),
                onPressed: canGoNext ? () => onChanged(next) : null,
              ),
            ],
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(period.label, textAlign: TextAlign.center),
          ),
      ],
    );
  }
}
