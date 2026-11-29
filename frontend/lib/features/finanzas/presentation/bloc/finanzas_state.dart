import 'package:equatable/equatable.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_category.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_movement.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_wallet.dart';

enum FinanzasStatus { loading, ready, error }

/// One-shot message for a snackbar. [id] grows on every message so the same
/// text shown twice is still a new event.
class FinanzasFeedback extends Equatable {
  final int id;
  final String message;
  final bool isError;

  const FinanzasFeedback({
    required this.id,
    required this.message,
    required this.isError,
  });

  @override
  List<Object?> get props => [id, message, isError];
}

class FinanzasState extends Equatable {
  final FinanzasStatus status;
  final List<FinanceCategory> categories;
  final List<FinanceWallet> wallets;

  /// Every movement of the user, newest first.
  final List<FinanceMovement> movements;

  /// Movements whose receipt is still uploading.
  final Set<String> uploadingReceiptIds;
  final String? loadError;
  final FinanzasFeedback? feedback;

  const FinanzasState({
    this.status = FinanzasStatus.loading,
    this.categories = const [],
    this.wallets = const [],
    this.movements = const [],
    this.uploadingReceiptIds = const {},
    this.loadError,
    this.feedback,
  });

  List<FinanceCategory> categoriesOf(FinanceMovementType type) =>
      categories.where((c) => c.type == type).toList();

  FinanceCategory? categoryById(String id) {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  FinanceWallet? walletById(String? id) {
    if (id == null) return null;
    for (final wallet in wallets) {
      if (wallet.id == id) return wallet;
    }
    return null;
  }

  FinanceMovement? movementById(String id) {
    for (final movement in movements) {
      if (movement.id == id) return movement;
    }
    return null;
  }

  FinanzasState copyWith({
    FinanzasStatus? status,
    List<FinanceCategory>? categories,
    List<FinanceWallet>? wallets,
    List<FinanceMovement>? movements,
    Set<String>? uploadingReceiptIds,
    String? loadError,
    FinanzasFeedback? feedback,
  }) {
    return FinanzasState(
      status: status ?? this.status,
      categories: categories ?? this.categories,
      wallets: wallets ?? this.wallets,
      movements: movements ?? this.movements,
      uploadingReceiptIds: uploadingReceiptIds ?? this.uploadingReceiptIds,
      loadError: loadError ?? this.loadError,
      feedback: feedback ?? this.feedback,
    );
  }

  @override
  List<Object?> get props => [
    status,
    categories,
    wallets,
    movements,
    uploadingReceiptIds,
    loadError,
    feedback,
  ];
}
