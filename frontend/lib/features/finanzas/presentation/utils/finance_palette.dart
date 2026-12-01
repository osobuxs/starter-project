import 'package:flutter/material.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';

/// The 12 colors a category can take. Distinct enough to tell slices apart
/// in the charts.
const financePalette = <Color>[
  Color(0xFFE53935), // red
  Color(0xFFD81B60), // pink
  Color(0xFF8E24AA), // purple
  Color(0xFF5E35B1), // deep purple
  Color(0xFF1E88E5), // blue
  Color(0xFF00ACC1), // cyan
  Color(0xFF00897B), // teal
  Color(0xFF43A047), // green
  Color(0xFFC0CA33), // lime
  Color(0xFFFDD835), // yellow
  Color(0xFFFB8C00), // orange
  Color(0xFF6D4C41), // brown
];

const financeIncomeColor = Color(0xFF2E7D32);
const financeExpenseColor = Color(0xFFC62828);

/// First palette color not used yet, so new categories differ by default.
Color nextFinanceColor(Iterable<int> usedColorValues) {
  final used = usedColorValues.toSet();
  for (final color in financePalette) {
    if (!used.contains(color.toARGB32())) return color;
  }
  return financePalette[used.length % financePalette.length];
}

/// Icon of each payment method.
IconData financePaymentIcon(FinancePaymentMethod method) => switch (method) {
  FinancePaymentMethod.cash => Icons.payments_outlined,
  FinancePaymentMethod.transfer => Icons.account_balance,
  FinancePaymentMethod.debit => Icons.credit_card,
};
