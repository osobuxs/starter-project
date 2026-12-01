import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_period.dart';

void main() {
  group('MonthPeriod', () {
    test('covers the whole month', () {
      const period = MonthPeriod(2026, 11);
      expect(period.start, DateTime(2026, 11));
      expect(period.end, DateTime(2026, 12));
      expect(period.contains(DateTime(2026, 11, 30, 23, 59)), isTrue);
      expect(period.contains(DateTime(2026, 12)), isFalse);
      expect(period.label, 'noviembre 2026');
    });

    test('previous and next cross the year', () {
      expect(const MonthPeriod(2026, 1).previous, const MonthPeriod(2025, 12));
      expect(const MonthPeriod(2026, 12).next, const MonthPeriod(2027, 1));
    });

    test('currentMonth uses the month of now', () {
      expect(
        FinancePeriod.currentMonth(DateTime(2026, 11, 29, 10)),
        const MonthPeriod(2026, 11),
      );
    });
  });

  group('WeekPeriod', () {
    test('runs Monday to Sunday', () {
      // 29/11/2026 is a Sunday.
      final week = WeekPeriod.containing(DateTime(2026, 11, 29, 18));
      expect(week.monday, DateTime(2026, 11, 23));
      expect(week.sunday, DateTime(2026, 11, 29));
      expect(week.end, DateTime(2026, 11, 30));
      expect(week.contains(DateTime(2026, 11, 23)), isTrue);
      expect(week.contains(DateTime(2026, 11, 30)), isFalse);
    });

    test('a Monday starts its own week', () {
      final week = WeekPeriod.containing(DateTime(2026, 11, 30, 9));
      expect(week.monday, DateTime(2026, 11, 30));
    });

    test('previous is the week before', () {
      final week = WeekPeriod.containing(DateTime(2026, 11, 25));
      expect(week.previous.monday, DateTime(2026, 11, 16));
      expect(week.next.monday, DateTime(2026, 11, 30));
    });
  });

  group('RangePeriod', () {
    test('includes both days, in any order', () {
      final range = RangePeriod(
        DateTime(2026, 11, 10, 15),
        DateTime(2026, 11, 1),
      );
      expect(range.firstDay, DateTime(2026, 11, 1));
      expect(range.lastDay, DateTime(2026, 11, 10));
      expect(range.dayCount, 10);
      expect(range.contains(DateTime(2026, 11, 10, 23, 59)), isTrue);
      expect(range.contains(DateTime(2026, 11, 11)), isFalse);
    });

    test('previous is the same number of days right before', () {
      final range = RangePeriod(DateTime(2026, 11, 1), DateTime(2026, 11, 10));
      final previous = range.previous;
      expect(previous.firstDay, DateTime(2026, 10, 22));
      expect(previous.lastDay, DateTime(2026, 10, 31));
      expect(previous.dayCount, 10);
    });

    test('a single day is a one-day range', () {
      final range = RangePeriod(DateTime(2026, 3, 1), DateTime(2026, 3, 1));
      expect(range.dayCount, 1);
      expect(range.previous.firstDay, DateTime(2026, 2, 28));
    });
  });

  test('GlobalPeriod contains everything and has no previous', () {
    const period = GlobalPeriod();
    expect(period.contains(DateTime(2001)), isTrue);
    expect(period.previous, isNull);
  });

  test('defaultPeriodOf anchors each kind on now', () {
    final now = DateTime(2026, 11, 29, 12);
    expect(
      defaultPeriodOf(FinancePeriodKind.month, now),
      const MonthPeriod(2026, 11),
    );
    expect(
      defaultPeriodOf(FinancePeriodKind.week, now),
      WeekPeriod.containing(now),
    );
    final range = defaultPeriodOf(FinancePeriodKind.range, now) as RangePeriod;
    expect(range.dayCount, 7);
    expect(range.lastDay, DateTime(2026, 11, 29));
    expect(
      defaultPeriodOf(FinancePeriodKind.global, now),
      const GlobalPeriod(),
    );
  });
}
