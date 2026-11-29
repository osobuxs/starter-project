import 'package:equatable/equatable.dart';

enum FinancePeriodKind { month, week, range, global }

const _monthNames = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);

String _shortDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

/// Date range that filters movements. [start] is inclusive and [end] is
/// exclusive; both are local midnights. The global period has no bounds.
sealed class FinancePeriod extends Equatable {
  const FinancePeriod();

  /// The month that contains [now].
  factory FinancePeriod.currentMonth(DateTime now) =>
      MonthPeriod(now.year, now.month);

  FinancePeriodKind get kind;

  DateTime? get start;

  DateTime? get end;

  /// Short human label, for example "noviembre 2026".
  String get label;

  /// Same-length period right before this one; null for the global period.
  FinancePeriod? get previous;

  /// Next period of the same kind; null for the global period.
  FinancePeriod? get next;

  bool contains(DateTime moment) {
    final from = start;
    final to = end;
    if (from == null || to == null) return true;
    return !moment.isBefore(from) && moment.isBefore(to);
  }
}

class MonthPeriod extends FinancePeriod {
  final int year;
  final int month;

  const MonthPeriod(this.year, this.month);

  @override
  FinancePeriodKind get kind => FinancePeriodKind.month;

  @override
  DateTime get start => DateTime(year, month);

  @override
  DateTime get end => DateTime(year, month + 1);

  @override
  String get label => '${_monthNames[month - 1]} $year';

  @override
  MonthPeriod get previous =>
      month == 1 ? MonthPeriod(year - 1, 12) : MonthPeriod(year, month - 1);

  @override
  MonthPeriod get next =>
      month == 12 ? MonthPeriod(year + 1, 1) : MonthPeriod(year, month + 1);

  @override
  List<Object?> get props => [year, month];
}

/// Monday-to-Sunday week.
class WeekPeriod extends FinancePeriod {
  /// Local midnight of the Monday that starts the week.
  final DateTime monday;

  const WeekPeriod._(this.monday);

  /// The week that contains [date].
  factory WeekPeriod.containing(DateTime date) {
    final day = _day(date);
    return WeekPeriod._(
      DateTime(day.year, day.month, day.day - (day.weekday - DateTime.monday)),
    );
  }

  @override
  FinancePeriodKind get kind => FinancePeriodKind.week;

  @override
  DateTime get start => monday;

  @override
  DateTime get end => DateTime(monday.year, monday.month, monday.day + 7);

  DateTime get sunday => DateTime(monday.year, monday.month, monday.day + 6);

  @override
  String get label => '${_shortDate(monday)} – ${_shortDate(sunday)}';

  @override
  WeekPeriod get previous => WeekPeriod._(
        DateTime(monday.year, monday.month, monday.day - 7),
      );

  @override
  WeekPeriod get next => WeekPeriod._(
        DateTime(monday.year, monday.month, monday.day + 7),
      );

  @override
  List<Object?> get props => [monday];
}

/// Inclusive range of whole days.
class RangePeriod extends FinancePeriod {
  final DateTime firstDay;
  final DateTime lastDay;

  const RangePeriod._(this.firstDay, this.lastDay);

  /// Builds the range from two days in any order.
  factory RangePeriod(DateTime from, DateTime to) {
    final a = _day(from);
    final b = _day(to);
    return a.isAfter(b) ? RangePeriod._(b, a) : RangePeriod._(a, b);
  }

  /// Number of days in the range, both ends included.
  int get dayCount => DateTime.utc(lastDay.year, lastDay.month, lastDay.day)
          .difference(
            DateTime.utc(firstDay.year, firstDay.month, firstDay.day),
          )
          .inDays +
      1;

  @override
  FinancePeriodKind get kind => FinancePeriodKind.range;

  @override
  DateTime get start => firstDay;

  @override
  DateTime get end => DateTime(lastDay.year, lastDay.month, lastDay.day + 1);

  @override
  String get label => '${_shortDate(firstDay)} – ${_shortDate(lastDay)}';

  /// The [dayCount] days right before this range.
  @override
  RangePeriod get previous => RangePeriod(
        DateTime(firstDay.year, firstDay.month, firstDay.day - dayCount),
        DateTime(firstDay.year, firstDay.month, firstDay.day - 1),
      );

  @override
  RangePeriod get next => RangePeriod(
        DateTime(lastDay.year, lastDay.month, lastDay.day + 1),
        DateTime(lastDay.year, lastDay.month, lastDay.day + dayCount),
      );

  @override
  List<Object?> get props => [firstDay, lastDay];
}

class GlobalPeriod extends FinancePeriod {
  const GlobalPeriod();

  @override
  FinancePeriodKind get kind => FinancePeriodKind.global;

  @override
  DateTime? get start => null;

  @override
  DateTime? get end => null;

  @override
  String get label => 'Todo el historial';

  @override
  FinancePeriod? get previous => null;

  @override
  FinancePeriod? get next => null;

  @override
  List<Object?> get props => const [];
}

/// Default period of a kind, anchored on [now].
FinancePeriod defaultPeriodOf(FinancePeriodKind kind, DateTime now) {
  switch (kind) {
    case FinancePeriodKind.month:
      return FinancePeriod.currentMonth(now);
    case FinancePeriodKind.week:
      return WeekPeriod.containing(now);
    case FinancePeriodKind.range:
      return RangePeriod(DateTime(now.year, now.month, now.day - 6), now);
    case FinancePeriodKind.global:
      return const GlobalPeriod();
  }
}
