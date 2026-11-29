import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:news_app_clean_architecture/core/resources/data_state.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/repository/finance_repository.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_validators.dart';

/// Receipts live in Storage at `users/{uid}/finance_receipts/{movementId}.jpg`.
class FinanceReceiptRepositoryImpl implements FinanceReceiptRepository {
  final FirebaseStorage _storage;

  FinanceReceiptRepositoryImpl(this._storage);

  static String pathFor(String uid, String movementId) =>
      'users/$uid/finance_receipts/$movementId.jpg';

  @override
  Future<DataState<String>> upload({
    required String uid,
    required String movementId,
    required String localPath,
  }) async {
    try {
      final file = File(localPath);
      final size = await file.length();
      if (size > FinanceLimits.receiptMaxBytes) {
        return DataFailed(Exception('La imagen supera los 5 MB.'));
      }
      final lower = localPath.toLowerCase();
      final contentType = lower.endsWith('.png') ? 'image/png' : 'image/jpeg';
      final path = pathFor(uid, movementId);
      await _storage
          .ref(path)
          .putFile(file, SettableMetadata(contentType: contentType));
      return DataSuccess(path);
    } on Exception catch (error) {
      return DataFailed(error);
    }
  }

  @override
  Future<DataState<String>> downloadUrl(String receiptPath) async {
    try {
      return DataSuccess(await _storage.ref(receiptPath).getDownloadURL());
    } on Exception catch (error) {
      return DataFailed(error);
    }
  }

  @override
  Future<DataState<void>> delete(String receiptPath) async {
    try {
      await _storage.ref(receiptPath).delete();
      return const DataSuccess(null);
    } on FirebaseException catch (error) {
      // Already gone: nothing left to clean up.
      if (error.code == 'object-not-found') return const DataSuccess(null);
      return DataFailed(error);
    } on Exception catch (error) {
      return DataFailed(error);
    }
  }
}
