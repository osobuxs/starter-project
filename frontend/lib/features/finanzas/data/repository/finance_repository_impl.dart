import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:news_app_clean_architecture/core/resources/data_state.dart';
import 'package:news_app_clean_architecture/features/finanzas/data/models/finance_models.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_category.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_movement.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_wallet.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/repository/finance_repository.dart';

/// Firestore implementation. Data lives under `users/{uid}/finance_*`.
class FinanceRepositoryImpl implements FinanceRepository {
  static const categoriesCollection = 'finance_categories';
  static const walletsCollection = 'finance_wallets';
  static const movementsCollection = 'finance_movements';

  final FirebaseFirestore _firestore;

  FinanceRepositoryImpl(this._firestore);

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _firestore.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _categories(String uid) =>
      _user(uid).collection(categoriesCollection);

  CollectionReference<Map<String, dynamic>> _wallets(String uid) =>
      _user(uid).collection(walletsCollection);

  CollectionReference<Map<String, dynamic>> _movements(String uid) =>
      _user(uid).collection(movementsCollection);

  Stream<DataState<List<T>>> _watch<T>(
    Query<Map<String, dynamic>> query,
    T Function(String id, Map<String, dynamic> json) map,
  ) {
    return query.snapshots().transform(
      StreamTransformer.fromHandlers(
        handleData: (snapshot, sink) => sink.add(
          DataSuccess(
            snapshot.docs.map((doc) => map(doc.id, doc.data())).toList(),
          ),
        ),
        handleError: (error, _, sink) => sink.add(
          DataFailed(error is Exception ? error : Exception('$error')),
        ),
      ),
    );
  }

  Future<DataState<void>> _write(Future<void> Function() action) async {
    try {
      await action();
      return const DataSuccess(null);
    } on Exception catch (error) {
      return DataFailed(error);
    }
  }

  @override
  Stream<DataState<List<FinanceCategory>>> watchCategories(String uid) =>
      _watch(
        _categories(uid).orderBy('nameKey'),
        FinanceCategoryModel.fromFirestore,
      );

  @override
  Stream<DataState<List<FinanceWallet>>> watchWallets(String uid) => _watch(
    _wallets(uid).orderBy('nameKey'),
    FinanceWalletModel.fromFirestore,
  );

  @override
  Stream<DataState<List<FinanceMovement>>> watchMovements(String uid) => _watch(
    _movements(uid).orderBy('occurredAt', descending: true),
    FinanceMovementModel.fromFirestore,
  );

  @override
  String newCategoryId(String uid) => _categories(uid).doc().id;

  @override
  String newWalletId(String uid) => _wallets(uid).doc().id;

  @override
  String newMovementId(String uid) => _movements(uid).doc().id;

  @override
  Future<DataState<void>> saveCategory(String uid, FinanceCategory category) =>
      _write(
        () => _categories(
          uid,
        ).doc(category.id).set(FinanceCategoryModel.toJson(category)),
      );

  @override
  Future<DataState<void>> deleteCategory(String uid, String categoryId) =>
      _write(() => _categories(uid).doc(categoryId).delete());

  @override
  Future<DataState<void>> saveWallet(String uid, FinanceWallet wallet) =>
      _write(
        () =>
            _wallets(uid).doc(wallet.id).set(FinanceWalletModel.toJson(wallet)),
      );

  @override
  Future<DataState<void>> deleteWallet(String uid, String walletId) =>
      _write(() => _wallets(uid).doc(walletId).delete());

  @override
  Future<DataState<void>> saveMovement(String uid, FinanceMovement movement) =>
      _write(
        () => _movements(
          uid,
        ).doc(movement.id).set(FinanceMovementModel.toJson(movement)),
      );

  @override
  Future<DataState<void>> deleteMovement(String uid, String movementId) =>
      _write(() => _movements(uid).doc(movementId).delete());

  @override
  Future<DataState<void>> setReceiptPath(
    String uid,
    String movementId,
    String? receiptPath,
  ) => _write(
    () => _movements(uid).doc(movementId).update({
      'receiptPath': receiptPath,
      // Deleted rather than set to false: valid for old and new rules.
      'receiptPending': FieldValue.delete(),
      'updatedAt': Timestamp.now(),
    }),
  );
}
