import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_money.dart';

/// Field limits shared by the forms and the Firestore rules.
class FinanceLimits {
  const FinanceLimits._();

  static const categoryNameMax = 40;
  static const walletNameMax = 30;
  static const descriptionMax = 120;
  static const recipientMax = 60;
  static const reimbursementPersonMax = 40;
  static const reimbursementsMax = 20;
  static const receiptMaxBytes = 5 * 1024 * 1024;

  /// Earliest date a movement can have.
  static final minOccurredAt = DateTime(2000);
}

/// Lowercase, accent-free, single-spaced key used to detect duplicated
/// names: "  Kiósco  " and "kiosco" share the key `kiosco`.
String financeNameKey(String name) {
  const accents = {
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'â': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ô': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'û': 'u',
    'ñ': 'n',
  };
  final lower = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  final buffer = StringBuffer();
  for (final char in lower.split('')) {
    buffer.write(accents[char] ?? char);
  }
  return buffer.toString();
}

/// Validation of every finance field. Each method returns the error message
/// to show, or null when the value is valid.
class FinanceValidators {
  const FinanceValidators._();

  static String? _requiredText(String? value, int max, String label) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Ingresá $label.';
    if (text.length > max) return 'Máximo $max caracteres.';
    return null;
  }

  static String? categoryName(String? value) =>
      _requiredText(value, FinanceLimits.categoryNameMax, 'un nombre');

  static String? walletName(String? value) =>
      _requiredText(value, FinanceLimits.walletNameMax, 'un nombre');

  static String? description(String? value) =>
      _requiredText(value, FinanceLimits.descriptionMax, 'una descripción');

  static String? recipient(String? value) {
    final text = value?.trim() ?? '';
    if (text.length > FinanceLimits.recipientMax) {
      return 'Máximo ${FinanceLimits.recipientMax} caracteres.';
    }
    return null;
  }

  static String? reimbursementPerson(String? value) => _requiredText(
    value,
    FinanceLimits.reimbursementPersonMax,
    'quién te pagó',
  );

  /// Checks every person and amount, and that the reimbursed total does not
  /// exceed what was paid.
  static String? reimbursements(
    int? paidCents,
    List<({String person, int? amountCents})> items,
  ) {
    if (items.length > FinanceLimits.reimbursementsMax) {
      return 'Máximo ${FinanceLimits.reimbursementsMax} personas.';
    }
    var total = 0;
    for (final item in items) {
      final error =
          reimbursementPerson(item.person) ?? amountCents(item.amountCents);
      if (error != null) return error;
      total += item.amountCents!;
    }
    if (paidCents != null && total > paidCents) {
      return 'Lo que te devolvieron no puede superar lo que pagaste.';
    }
    return null;
  }

  static String? amountInput(String? value) {
    final cents = FinanceMoney.parseInput(value ?? '');
    return amountCents(cents);
  }

  static String? amountCents(int? cents) {
    if (cents == null) return 'Ingresá un monto.';
    if (cents <= 0) return 'El monto tiene que ser mayor a \$ 0,00.';
    if (cents > FinanceMoney.maxCents) {
      return 'El monto máximo es ${FinanceMoney.format(FinanceMoney.maxCents)}.';
    }
    return null;
  }

  static String? occurredAt(DateTime? value, DateTime now) {
    if (value == null) return 'Elegí la fecha y la hora.';
    if (value.isBefore(FinanceLimits.minOccurredAt)) {
      return 'La fecha no puede ser anterior al 01/01/2000.';
    }
    if (value.isAfter(now)) return 'La fecha no puede ser futura.';
    return null;
  }

  static String? categoryId(String? value) =>
      (value == null || value.isEmpty) ? 'Elegí una categoría.' : null;

  static String? paymentMethod(FinancePaymentMethod? value) =>
      value == null ? 'Elegí el medio de pago.' : null;

  static String? wallet(FinancePaymentMethod? method, String? walletId) {
    if (method == null || !method.usesWallet) return null;
    return (walletId == null || walletId.isEmpty)
        ? 'Elegí la billetera con la que pagaste.'
        : null;
  }

  /// True when [name] collides with another item's name. [ownId] is the item
  /// being edited, so it does not collide with itself.
  static bool isDuplicateName(
    String name,
    Iterable<({String id, String name})> existing, {
    String? ownId,
  }) {
    final key = financeNameKey(name);
    return existing.any(
      (item) => item.id != ownId && financeNameKey(item.name) == key,
    );
  }
}
