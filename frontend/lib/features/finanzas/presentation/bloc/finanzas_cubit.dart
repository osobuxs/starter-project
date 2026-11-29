import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:news_app_clean_architecture/core/resources/data_state.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_category.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_movement.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_wallet.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/repository/finance_repository.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_validators.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_state.dart';

/// What the movement form submits.
class FinanceMovementDraft {
  final FinanceMovementType type;
  final int? amountCents;
  final String? categoryId;
  final String description;

  /// Null means "now" (the "use current date and time" checkbox).
  final DateTime? occurredAt;
  final FinancePaymentMethod? paymentMethod;
  final String? walletId;
  final String? recipient;

  const FinanceMovementDraft({
    required this.type,
    required this.amountCents,
    required this.categoryId,
    required this.description,
    this.occurredAt,
    this.paymentMethod,
    this.walletId,
    this.recipient,
  });
}

/// Result of creating or editing a category or wallet.
typedef FinanceSaveResult<T> = ({T? item, String? error});

/// Holds the finance data of the signed-in user for the whole module and
/// applies every change optimistically: Firestore's local cache updates the
/// streams right away and the server write continues in the background.
class FinanzasCubit extends Cubit<FinanzasState> {
  final FinanceRepository _repository;
  final FinanceReceiptRepository _receipts;
  final FirebaseAuth _auth;
  final DateTime Function() _now;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  bool _categoriesLoaded = false;
  bool _walletsLoaded = false;
  bool _movementsLoaded = false;
  int _feedbackId = 0;

  FinanzasCubit(
    this._repository,
    this._receipts,
    this._auth, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const FinanzasState());

  String? get _uid => _auth.currentUser?.uid;

  void start() {
    final uid = _uid;
    if (uid == null) {
      emit(
        state.copyWith(
          status: FinanzasStatus.error,
          loadError: 'Iniciá sesión para ver tus finanzas.',
        ),
      );
      return;
    }
    _subscriptions
      ..add(
        _repository.watchCategories(uid).listen((result) {
          if (result is DataSuccess<List<FinanceCategory>>) {
            _categoriesLoaded = true;
            _emitData(categories: result.data);
          } else {
            _onLoadError();
          }
        }),
      )
      ..add(
        _repository.watchWallets(uid).listen((result) {
          if (result is DataSuccess<List<FinanceWallet>>) {
            _walletsLoaded = true;
            _emitData(wallets: result.data);
          } else {
            _onLoadError();
          }
        }),
      )
      ..add(
        _repository.watchMovements(uid).listen((result) {
          if (result is DataSuccess<List<FinanceMovement>>) {
            _movementsLoaded = true;
            _emitData(movements: result.data);
          } else {
            _onLoadError();
          }
        }),
      );
  }

  void _emitData({
    List<FinanceCategory>? categories,
    List<FinanceWallet>? wallets,
    List<FinanceMovement>? movements,
  }) {
    final ready = _categoriesLoaded && _walletsLoaded && _movementsLoaded;
    emit(
      state.copyWith(
        status: ready ? FinanzasStatus.ready : state.status,
        categories: categories,
        wallets: wallets,
        movements: movements,
      ),
    );
  }

  void _onLoadError() {
    if (state.status == FinanzasStatus.ready) {
      _notify('No se pudieron actualizar tus finanzas.', isError: true);
      return;
    }
    emit(
      state.copyWith(
        status: FinanzasStatus.error,
        loadError: 'No se pudieron cargar tus finanzas. Revisá tu conexión.',
      ),
    );
  }

  void _notify(String message, {bool isError = false}) {
    if (isClosed) return;
    emit(
      state.copyWith(
        feedback: FinanzasFeedback(
          id: ++_feedbackId,
          message: message,
          isError: isError,
        ),
      ),
    );
  }

  /// Fires a write without blocking the UI; reports a failure when the
  /// server rejects it.
  void _background(Future<DataState<void>> write, String failureMessage) {
    write.then((result) {
      if (result is DataFailed) _notify(failureMessage, isError: true);
    });
  }

  // ---- Categories ----

  FinanceSaveResult<FinanceCategory> saveCategory({
    String? id,
    required String name,
    required FinanceMovementType type,
    required int colorValue,
  }) {
    final uid = _uid;
    if (uid == null) return (item: null, error: 'Iniciá sesión.');
    final error = FinanceValidators.categoryName(name);
    if (error != null) return (item: null, error: error);
    final siblings = state
        .categoriesOf(type)
        .map((c) => (id: c.id, name: c.name));
    if (FinanceValidators.isDuplicateName(name, siblings, ownId: id)) {
      return (item: null, error: 'Ya tenés una categoría con ese nombre.');
    }

    final existing = id == null ? null : state.categoryById(id);
    final category =
        existing?.copyWith(name: name.trim(), colorValue: colorValue) ??
        FinanceCategory(
          id: _repository.newCategoryId(uid),
          name: name.trim(),
          type: type,
          colorValue: colorValue,
          createdAt: _now(),
        );
    _background(
      _repository.saveCategory(uid, category),
      'No se pudo guardar la categoría.',
    );
    return (item: category, error: null);
  }

  void deleteCategory(String id) {
    final uid = _uid;
    if (uid == null) return;
    _background(
      _repository.deleteCategory(uid, id),
      'No se pudo borrar la categoría.',
    );
  }

  // ---- Wallets ----

  FinanceSaveResult<FinanceWallet> saveWallet({
    String? id,
    required String name,
  }) {
    final uid = _uid;
    if (uid == null) return (item: null, error: 'Iniciá sesión.');
    final error = FinanceValidators.walletName(name);
    if (error != null) return (item: null, error: error);
    final siblings = state.wallets.map((w) => (id: w.id, name: w.name));
    if (FinanceValidators.isDuplicateName(name, siblings, ownId: id)) {
      return (item: null, error: 'Ya tenés una billetera con ese nombre.');
    }

    final existing = state.walletById(id);
    final wallet =
        existing?.copyWith(name: name.trim()) ??
        FinanceWallet(
          id: _repository.newWalletId(uid),
          name: name.trim(),
          createdAt: _now(),
        );
    _background(
      _repository.saveWallet(uid, wallet),
      'No se pudo guardar la billetera.',
    );
    return (item: wallet, error: null);
  }

  void deleteWallet(String id) {
    final uid = _uid;
    if (uid == null) return;
    _background(
      _repository.deleteWallet(uid, id),
      'No se pudo borrar la billetera.',
    );
  }

  // ---- Movements ----

  /// Validates and saves a movement. Returns the error to show, or null when
  /// it was saved. With [newReceiptPath] the image uploads in the background;
  /// [removeReceipt] clears the current one.
  String? saveMovement(
    FinanceMovementDraft draft, {
    String? id,
    String? newReceiptPath,
    bool removeReceipt = false,
  }) {
    final uid = _uid;
    if (uid == null) return 'Iniciá sesión.';
    final now = _now();
    final occurredAt = draft.occurredAt ?? now;
    final isExpense = draft.type == FinanceMovementType.expense;

    final error =
        FinanceValidators.amountCents(draft.amountCents) ??
        FinanceValidators.categoryId(draft.categoryId) ??
        FinanceValidators.description(draft.description) ??
        FinanceValidators.occurredAt(occurredAt, now) ??
        (isExpense
            ? FinanceValidators.paymentMethod(draft.paymentMethod)
            : null) ??
        (isExpense
            ? FinanceValidators.wallet(draft.paymentMethod, draft.walletId)
            : null) ??
        (isExpense ? FinanceValidators.recipient(draft.recipient) : null);
    if (error != null) return error;

    final existing = id == null ? null : state.movementById(id);
    final movementId = existing?.id ?? _repository.newMovementId(uid);
    final isTransfer = draft.paymentMethod == FinancePaymentMethod.transfer;
    final recipient = draft.recipient?.trim();
    final oldReceipt = existing?.receiptPath;

    final movement = FinanceMovement(
      id: movementId,
      type: draft.type,
      amountCents: draft.amountCents!,
      categoryId: draft.categoryId!,
      description: draft.description.trim(),
      occurredAt: occurredAt,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      paymentMethod: isExpense ? draft.paymentMethod : null,
      walletId: isExpense && isTransfer ? draft.walletId : null,
      recipient: isExpense && recipient != null && recipient.isNotEmpty
          ? recipient
          : null,
      receiptPath: isExpense && !removeReceipt ? oldReceipt : null,
    );

    _background(
      _repository.saveMovement(uid, movement),
      'No se pudo guardar el movimiento.',
    );

    if (removeReceipt && oldReceipt != null) {
      _receipts.delete(oldReceipt);
    }
    if (isExpense && newReceiptPath != null) {
      _uploadReceipt(uid, movementId, newReceiptPath);
    }
    return null;
  }

  Future<void> _uploadReceipt(
    String uid,
    String movementId,
    String localPath,
  ) async {
    emit(
      state.copyWith(
        uploadingReceiptIds: {...state.uploadingReceiptIds, movementId},
      ),
    );
    final result = await _receipts.upload(
      uid: uid,
      movementId: movementId,
      localPath: localPath,
    );
    if (isClosed) return;
    emit(
      state.copyWith(
        uploadingReceiptIds: {...state.uploadingReceiptIds}..remove(movementId),
      ),
    );
    if (result is DataSuccess<String>) {
      _background(
        _repository.setReceiptPath(uid, movementId, result.data),
        'No se pudo asociar el comprobante.',
      );
    } else {
      _notify(
        'El movimiento se guardó, pero no se pudo subir el comprobante. '
        'Editalo para volver a intentarlo.',
        isError: true,
      );
    }
  }

  void deleteMovement(String id) {
    final uid = _uid;
    if (uid == null) return;
    final receipt = state.movementById(id)?.receiptPath;
    _background(
      _repository.deleteMovement(uid, id),
      'No se pudo borrar el movimiento.',
    );
    if (receipt != null) _receipts.delete(receipt);
  }

  Future<String?> receiptUrl(String receiptPath) async {
    final result = await _receipts.downloadUrl(receiptPath);
    return result is DataSuccess<String> ? result.data : null;
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
