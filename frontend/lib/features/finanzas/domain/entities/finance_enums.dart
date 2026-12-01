/// Whether a movement or category is money coming in or going out.
enum FinanceMovementType {
  income('income'),
  expense('expense');

  final String wireName;

  const FinanceMovementType(this.wireName);

  static FinanceMovementType fromWire(String? value) =>
      value == expense.wireName ? expense : income;
}

/// How an expense was paid.
enum FinancePaymentMethod {
  cash('cash'),
  transfer('transfer'),
  debit('debit');

  final String wireName;

  const FinancePaymentMethod(this.wireName);

  /// Transfers and debit payments always say which wallet paid.
  bool get usesWallet => this != cash;

  /// Name shown in the app and in the Excel export.
  String get label => switch (this) {
    cash => 'Efectivo',
    transfer => 'Transferencia',
    debit => 'Débito',
  };

  static FinancePaymentMethod? fromWire(String? value) {
    for (final method in values) {
      if (method.wireName == value) return method;
    }
    return null;
  }
}
