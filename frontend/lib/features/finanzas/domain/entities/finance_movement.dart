import 'package:equatable/equatable.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';

/// Money someone gave back for their share of an expense.
class FinanceReimbursement extends Equatable {
  final String person;
  final int amountCents;

  const FinanceReimbursement({required this.person, required this.amountCents});

  @override
  List<Object?> get props => [person, amountCents];
}

/// An income or an expense. Amounts are integer cents.
///
/// Payment fields ([paymentMethod], [walletId], [recipient], [receiptPath],
/// [reimbursements]) only apply to expenses and are empty on incomes.
class FinanceMovement extends Equatable {
  final String id;
  final FinanceMovementType type;
  final int amountCents;

  /// May point to a deleted category; it is then shown as "Sin categoría".
  final String categoryId;
  final String description;

  /// When the movement happened (current time or picked by the user).
  final DateTime occurredAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  final FinancePaymentMethod? paymentMethod;

  /// Required for transfers and debit, null for cash. May point to a deleted
  /// wallet.
  final String? walletId;
  final String? recipient;

  /// Storage path of the receipt image, once uploaded.
  final String? receiptPath;

  /// True while the receipt only exists on this phone (saved locally, not
  /// uploaded to Storage yet). Pending receipts are uploaded later with
  /// "Subir comprobantes" in the settings screen.
  final bool receiptPending;

  /// Shares other people paid back (cashback). [amountCents] stays what was
  /// paid; totals use [netCents], what was really spent.
  final List<FinanceReimbursement> reimbursements;

  const FinanceMovement({
    required this.id,
    required this.type,
    required this.amountCents,
    required this.categoryId,
    required this.description,
    required this.occurredAt,
    required this.createdAt,
    required this.updatedAt,
    this.paymentMethod,
    this.walletId,
    this.recipient,
    this.receiptPath,
    this.receiptPending = false,
    this.reimbursements = const [],
  });

  bool get isExpense => type == FinanceMovementType.expense;

  int get reimbursedCents =>
      reimbursements.fold(0, (sum, r) => sum + r.amountCents);

  bool get hasReimbursements => reimbursements.isNotEmpty;

  /// What the movement really adds to the totals: the paid amount minus what
  /// was paid back.
  int get netCents => amountCents - reimbursedCents;

  /// Whether the movement has a receipt, uploaded or only on this phone.
  bool get hasReceipt => receiptPath != null || receiptPending;

  FinanceMovement copyWith({
    int? amountCents,
    String? categoryId,
    String? description,
    DateTime? occurredAt,
    DateTime? updatedAt,
    FinancePaymentMethod? paymentMethod,
    String? walletId,
    bool clearWallet = false,
    String? recipient,
    bool clearRecipient = false,
    String? receiptPath,
    bool clearReceipt = false,
    bool? receiptPending,
    List<FinanceReimbursement>? reimbursements,
  }) {
    return FinanceMovement(
      id: id,
      type: type,
      amountCents: amountCents ?? this.amountCents,
      categoryId: categoryId ?? this.categoryId,
      description: description ?? this.description,
      occurredAt: occurredAt ?? this.occurredAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      walletId: clearWallet ? null : (walletId ?? this.walletId),
      recipient: clearRecipient ? null : (recipient ?? this.recipient),
      receiptPath: clearReceipt ? null : (receiptPath ?? this.receiptPath),
      receiptPending: receiptPending ?? this.receiptPending,
      reimbursements: reimbursements ?? this.reimbursements,
    );
  }

  @override
  List<Object?> get props => [
    id,
    type,
    amountCents,
    categoryId,
    description,
    occurredAt,
    createdAt,
    updatedAt,
    paymentMethod,
    walletId,
    recipient,
    receiptPath,
    receiptPending,
    reimbursements,
  ];
}
