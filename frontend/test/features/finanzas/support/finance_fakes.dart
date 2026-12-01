import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/core/resources/data_state.dart';
import 'package:news_app_clean_architecture/features/finanzas/data/repository/finance_repository_impl.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_category.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_movement.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_wallet.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/repository/finance_repository.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_cubit.dart';

const testUid = 'user-1';

class FakeFinanceUser extends Fake implements User {
  @override
  final String uid;

  FakeFinanceUser(this.uid);
}

class FakeFinanceAuth extends Fake implements FirebaseAuth {
  @override
  User? currentUser;

  FakeFinanceAuth({String? uid = testUid})
    : currentUser = uid == null ? null : FakeFinanceUser(uid);
}

class FakeReceiptRepository implements FinanceReceiptRepository {
  final uploads = <String>[];
  final deleted = <String>[];
  bool failUpload = false;

  @override
  Future<DataState<String>> upload({
    required String uid,
    required String movementId,
    required String localPath,
  }) async {
    uploads.add(localPath);
    if (failUpload) return DataFailed(Exception('upload failed'));
    return DataSuccess('users/$uid/finance_receipts/$movementId.jpg');
  }

  @override
  Future<DataState<String>> downloadUrl(String receiptPath) async =>
      DataFailed(Exception('no network in tests'));

  @override
  Future<DataState<void>> delete(String receiptPath) async {
    deleted.add(receiptPath);
    return const DataSuccess(null);
  }
}

class FakeLocalReceiptRepository implements FinanceLocalReceiptRepository {
  /// movementId -> source path of the copied image.
  final files = <String, String>{};
  bool failSave = false;

  @override
  Future<String> save(String movementId, String sourcePath) async {
    if (failSave) throw const FileSystemException('disk full');
    files[movementId] = sourcePath;
    return 'local/$movementId.jpg';
  }

  @override
  Future<String?> find(String movementId) async =>
      files.containsKey(movementId) ? 'local/$movementId.jpg' : null;

  @override
  Future<void> delete(String movementId) async => files.remove(movementId);
}

/// Real Firestore repository over an in-memory database, so streams and
/// optimistic writes behave like the app.
class FinanceTestHarness {
  final FakeFirebaseFirestore firestore = FakeFirebaseFirestore();
  late final FinanceRepositoryImpl repository = FinanceRepositoryImpl(
    firestore,
  );
  final FakeReceiptRepository receipts = FakeReceiptRepository();
  final FakeLocalReceiptRepository localReceipts = FakeLocalReceiptRepository();
  final FakeFinanceAuth auth;

  FinanceTestHarness({String? uid = testUid})
    : auth = FakeFinanceAuth(uid: uid);

  FinanzasCubit cubit({DateTime Function()? now}) =>
      FinanzasCubit(repository, receipts, localReceipts, auth, now: now);

  Future<FinanceCategory> addCategory(
    String id,
    String name, {
    FinanceMovementType type = FinanceMovementType.expense,
    int colorValue = 0xFF1E88E5,
  }) async {
    final category = FinanceCategory(
      id: id,
      name: name,
      type: type,
      colorValue: colorValue,
      createdAt: DateTime(2026),
    );
    await repository.saveCategory(testUid, category);
    return category;
  }

  Future<FinanceWallet> addWallet(String id, String name) async {
    final wallet = FinanceWallet(id: id, name: name, createdAt: DateTime(2026));
    await repository.saveWallet(testUid, wallet);
    return wallet;
  }

  Future<FinanceMovement> addMovement(
    String id, {
    FinanceMovementType type = FinanceMovementType.expense,
    required int cents,
    required String categoryId,
    required DateTime at,
    String description = 'Movimiento',
    FinancePaymentMethod? method,
    String? walletId,
    String? receiptPath,
  }) async {
    final isExpense = type == FinanceMovementType.expense;
    final movement = FinanceMovement(
      id: id,
      type: type,
      amountCents: cents,
      categoryId: categoryId,
      description: description,
      occurredAt: at,
      createdAt: at,
      updatedAt: at,
      paymentMethod: isExpense ? (method ?? FinancePaymentMethod.cash) : null,
      walletId: walletId,
      receiptPath: receiptPath,
    );
    await repository.saveMovement(testUid, movement);
    return movement;
  }
}
