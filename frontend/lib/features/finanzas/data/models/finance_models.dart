import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_category.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_movement.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_wallet.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_validators.dart';

DateTime _date(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return DateTime.fromMillisecondsSinceEpoch(0);
}

String? _optionalText(Object? value) {
  final text = (value as String?)?.trim();
  return (text == null || text.isEmpty) ? null : text;
}

/// Firestore mapping of the finance entities. Field names match the schema
/// in docs/PRD_FINANZAS.md and backend/firestore.rules.
class FinanceCategoryModel {
  const FinanceCategoryModel._();

  static Map<String, dynamic> toJson(FinanceCategory category) => {
    'name': category.name.trim(),
    'nameKey': financeNameKey(category.name),
    'type': category.type.wireName,
    'colorValue': category.colorValue,
    'createdAt': Timestamp.fromDate(category.createdAt),
  };

  static FinanceCategory fromFirestore(String id, Map<String, dynamic> json) =>
      FinanceCategory(
        id: id,
        name: json['name'] as String? ?? '',
        type: FinanceMovementType.fromWire(json['type'] as String?),
        colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF9E9E9E,
        createdAt: _date(json['createdAt']),
      );
}

class FinanceWalletModel {
  const FinanceWalletModel._();

  static Map<String, dynamic> toJson(FinanceWallet wallet) => {
    'name': wallet.name.trim(),
    'nameKey': financeNameKey(wallet.name),
    'createdAt': Timestamp.fromDate(wallet.createdAt),
  };

  static FinanceWallet fromFirestore(String id, Map<String, dynamic> json) =>
      FinanceWallet(
        id: id,
        name: json['name'] as String? ?? '',
        createdAt: _date(json['createdAt']),
      );
}

class FinanceMovementModel {
  const FinanceMovementModel._();

  static Map<String, dynamic> toJson(FinanceMovement movement) {
    final json = <String, dynamic>{
      'type': movement.type.wireName,
      'amountCents': movement.amountCents,
      'categoryId': movement.categoryId,
      'description': movement.description.trim(),
      'occurredAt': Timestamp.fromDate(movement.occurredAt),
      'createdAt': Timestamp.fromDate(movement.createdAt),
      'updatedAt': Timestamp.fromDate(movement.updatedAt),
    };
    if (movement.isExpense) {
      final method = movement.paymentMethod ?? FinancePaymentMethod.cash;
      json.addAll({
        'paymentMethod': method.wireName,
        'walletId': method.usesWallet ? movement.walletId : null,
        'recipient': _optionalText(movement.recipient),
        'receiptPath': movement.receiptPath,
      });
      // Only written while true, so expenses without a pending receipt stay
      // valid for rules deployed before this field existed.
      if (movement.receiptPending) json['receiptPending'] = true;
      // Same idea: only written when there is something paid back.
      if (movement.hasReimbursements) {
        json['reimbursements'] = [
          for (final r in movement.reimbursements)
            {'person': r.person.trim(), 'amountCents': r.amountCents},
        ];
      }
    }
    return json;
  }

  static FinanceMovement fromFirestore(String id, Map<String, dynamic> json) {
    final type = FinanceMovementType.fromWire(json['type'] as String?);
    final isExpense = type == FinanceMovementType.expense;
    return FinanceMovement(
      id: id,
      type: type,
      amountCents: (json['amountCents'] as num?)?.toInt() ?? 0,
      categoryId: json['categoryId'] as String? ?? '',
      description: json['description'] as String? ?? '',
      occurredAt: _date(json['occurredAt']),
      createdAt: _date(json['createdAt']),
      updatedAt: _date(json['updatedAt']),
      paymentMethod: isExpense
          ? (FinancePaymentMethod.fromWire(json['paymentMethod'] as String?) ??
                FinancePaymentMethod.cash)
          : null,
      walletId: isExpense ? json['walletId'] as String? : null,
      recipient: isExpense ? _optionalText(json['recipient']) : null,
      receiptPath: isExpense ? json['receiptPath'] as String? : null,
      receiptPending: isExpense && json['receiptPending'] == true,
      reimbursements: isExpense
          ? _reimbursements(json['reimbursements'])
          : const [],
    );
  }

  static List<FinanceReimbursement> _reimbursements(Object? value) {
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is Map)
          FinanceReimbursement(
            person: (item['person'] as String? ?? '').trim(),
            amountCents: (item['amountCents'] as num?)?.toInt() ?? 0,
          ),
    ];
  }
}
