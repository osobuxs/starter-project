import 'package:equatable/equatable.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_category.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_movement.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_period.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_wallet.dart';

const uncategorizedLabel = 'Sin categoría';
const deletedWalletLabel = 'Billetera eliminada';

/// Grey used for movements whose category was deleted.
const uncategorizedColorValue = 0xFF9E9E9E;

/// Income and expense totals of a period.
class FinanceTotals extends Equatable {
  final int incomeCents;
  final int expenseCents;

  const FinanceTotals({required this.incomeCents, required this.expenseCents});

  static const zero = FinanceTotals(incomeCents: 0, expenseCents: 0);

  int get balanceCents => incomeCents - expenseCents;

  int of(FinanceMovementType type) =>
      type == FinanceMovementType.income ? incomeCents : expenseCents;

  @override
  List<Object?> get props => [incomeCents, expenseCents];
}

/// One row of the per-category breakdown.
class FinanceCategoryShare extends Equatable {
  /// Null groups movements of deleted categories ("Sin categoría").
  final String? categoryId;
  final String name;
  final int colorValue;
  final int amountCents;

  /// Share of the type total, 0–100.
  final double percent;

  /// Amount in the compared period; null without comparison.
  final int? comparedCents;

  const FinanceCategoryShare({
    required this.categoryId,
    required this.name,
    required this.colorValue,
    required this.amountCents,
    required this.percent,
    this.comparedCents,
  });

  int? get differenceCents =>
      comparedCents == null ? null : amountCents - comparedCents!;

  @override
  List<Object?> get props => [
    categoryId,
    name,
    colorValue,
    amountCents,
    percent,
    comparedCents,
  ];
}

/// Spent amount with one wallet, by transfer or debit (null id = deleted
/// wallet).
class FinanceWalletShare extends Equatable {
  final String? walletId;
  final String name;
  final int amountCents;

  const FinanceWalletShare({
    required this.walletId,
    required this.name,
    required this.amountCents,
  });

  @override
  List<Object?> get props => [walletId, name, amountCents];
}

/// Everything the Resumen tab shows for a period.
class FinanceSummary extends Equatable {
  final FinancePeriod period;
  final FinancePeriod? comparedPeriod;
  final FinanceTotals totals;

  /// Totals of [comparedPeriod]; null without comparison.
  final FinanceTotals? comparedTotals;
  final List<FinanceCategoryShare> incomeByCategory;
  final List<FinanceCategoryShare> expenseByCategory;
  final int cashCents;
  final int transferCents;
  final int debitCents;

  /// Transfers and debit payments grouped by wallet.
  final List<FinanceWalletShare> byWallet;

  /// Movements of [period], newest first.
  final List<FinanceMovement> movements;

  const FinanceSummary({
    required this.period,
    required this.comparedPeriod,
    required this.totals,
    required this.comparedTotals,
    required this.incomeByCategory,
    required this.expenseByCategory,
    required this.cashCents,
    required this.transferCents,
    required this.debitCents,
    required this.byWallet,
    required this.movements,
  });

  List<FinanceCategoryShare> byCategory(FinanceMovementType type) =>
      type == FinanceMovementType.income ? incomeByCategory : expenseByCategory;

  @override
  List<Object?> get props => [
    period,
    comparedPeriod,
    totals,
    comparedTotals,
    incomeByCategory,
    expenseByCategory,
    cashCents,
    transferCents,
    debitCents,
    byWallet,
    movements,
  ];
}

/// Pure calculations behind the lists and the Resumen tab.
class FinanceSummaryCalculator {
  const FinanceSummaryCalculator._();

  /// Movements of [type] inside [period], newest first.
  static List<FinanceMovement> filter(
    Iterable<FinanceMovement> movements, {
    required FinancePeriod period,
    FinanceMovementType? type,
  }) {
    final result =
        movements
            .where((m) => type == null || m.type == type)
            .where((m) => period.contains(m.occurredAt))
            .toList()
          ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return result;
  }

  /// Totals use [FinanceMovement.netCents]: an expense counts only what was
  /// really spent after others paid back their share.
  static int total(Iterable<FinanceMovement> movements) =>
      movements.fold(0, (sum, m) => sum + m.netCents);

  static FinanceTotals totalsOf(Iterable<FinanceMovement> movements) {
    var income = 0;
    var expense = 0;
    for (final m in movements) {
      if (m.type == FinanceMovementType.income) {
        income += m.netCents;
      } else {
        expense += m.netCents;
      }
    }
    return FinanceTotals(incomeCents: income, expenseCents: expense);
  }

  /// Relative change from [previous] to [current] (0.12 = +12 %). Null when
  /// [previous] is 0, since there is nothing to compare against.
  static double? variation(int current, int previous) {
    if (previous == 0) return null;
    return (current - previous) / previous.abs();
  }

  static FinanceSummary compute({
    required Iterable<FinanceMovement> movements,
    required Iterable<FinanceCategory> categories,
    required Iterable<FinanceWallet> wallets,
    required FinancePeriod period,
    FinancePeriod? comparedPeriod,
  }) {
    final all = movements.toList();
    final current = filter(all, period: period);
    final compared = comparedPeriod == null
        ? null
        : filter(all, period: comparedPeriod);

    final categoriesById = {for (final c in categories) c.id: c};
    final walletsById = {for (final w in wallets) w.id: w};

    var cash = 0;
    var transfer = 0;
    var debit = 0;
    final byWallet = <String?, int>{};
    for (final m in current) {
      if (!m.isExpense) continue;
      final method = m.paymentMethod ?? FinancePaymentMethod.cash;
      switch (method) {
        case FinancePaymentMethod.cash:
          cash += m.netCents;
        case FinancePaymentMethod.transfer:
          transfer += m.netCents;
        case FinancePaymentMethod.debit:
          debit += m.netCents;
      }
      if (method.usesWallet) {
        final key = walletsById.containsKey(m.walletId) ? m.walletId : null;
        byWallet[key] = (byWallet[key] ?? 0) + m.netCents;
      }
    }

    final walletShares =
        byWallet.entries
            .map(
              (e) => FinanceWalletShare(
                walletId: e.key,
                name: e.key == null
                    ? deletedWalletLabel
                    : walletsById[e.key]!.name,
                amountCents: e.value,
              ),
            )
            .toList()
          ..sort((a, b) => b.amountCents.compareTo(a.amountCents));

    return FinanceSummary(
      period: period,
      comparedPeriod: comparedPeriod,
      totals: totalsOf(current),
      comparedTotals: compared == null ? null : totalsOf(compared),
      incomeByCategory: _shares(
        FinanceMovementType.income,
        current,
        compared,
        categoriesById,
      ),
      expenseByCategory: _shares(
        FinanceMovementType.expense,
        current,
        compared,
        categoriesById,
      ),
      cashCents: cash,
      transferCents: transfer,
      debitCents: debit,
      byWallet: walletShares,
      movements: current,
    );
  }

  static Map<String?, int> _amountsByCategory(
    Iterable<FinanceMovement> movements,
    FinanceMovementType type,
    Map<String, FinanceCategory> categoriesById,
  ) {
    final amounts = <String?, int>{};
    for (final m in movements) {
      if (m.type != type) continue;
      final key = categoriesById.containsKey(m.categoryId)
          ? m.categoryId
          : null;
      amounts[key] = (amounts[key] ?? 0) + m.netCents;
    }
    return amounts;
  }

  static List<FinanceCategoryShare> _shares(
    FinanceMovementType type,
    List<FinanceMovement> current,
    List<FinanceMovement>? compared,
    Map<String, FinanceCategory> categoriesById,
  ) {
    final amounts = _amountsByCategory(current, type, categoriesById);
    final comparedAmounts = compared == null
        ? null
        : _amountsByCategory(compared, type, categoriesById);
    final total = amounts.values.fold(0, (sum, v) => sum + v);

    // Categories present in either period, so a category that dropped to 0
    // still shows its difference.
    final keys = {...amounts.keys, ...?comparedAmounts?.keys};
    final shares =
        keys.map((key) {
          final amount = amounts[key] ?? 0;
          final category = key == null ? null : categoriesById[key];
          return FinanceCategoryShare(
            categoryId: key,
            name: category?.name ?? uncategorizedLabel,
            colorValue: category?.colorValue ?? uncategorizedColorValue,
            amountCents: amount,
            percent: total == 0 ? 0 : amount * 100 / total,
            comparedCents: comparedAmounts == null
                ? null
                : (comparedAmounts[key] ?? 0),
          );
        }).toList()..sort((a, b) {
          final byAmount = b.amountCents.compareTo(a.amountCents);
          return byAmount != 0 ? byAmount : a.name.compareTo(b.name);
        });
    return shares;
  }
}
