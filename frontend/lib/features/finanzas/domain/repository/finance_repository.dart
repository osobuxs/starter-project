import 'package:news_app_clean_architecture/core/resources/data_state.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_category.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_movement.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_wallet.dart';

/// Finance data of one user. Every method is scoped to [uid]; the Firestore
/// rules reject access to any other user's data.
///
/// Writes are applied to the local cache right away (the streams emit them
/// before the server confirms), so callers do not need to wait for the
/// returned future to update the UI.
abstract class FinanceRepository {
  Stream<DataState<List<FinanceCategory>>> watchCategories(String uid);

  Stream<DataState<List<FinanceWallet>>> watchWallets(String uid);

  /// Every movement of the user, newest first.
  Stream<DataState<List<FinanceMovement>>> watchMovements(String uid);

  /// New document ids, so an item can be shown before it is written.
  String newCategoryId(String uid);

  String newWalletId(String uid);

  String newMovementId(String uid);

  /// Creates or replaces the category with [category.id].
  Future<DataState<void>> saveCategory(String uid, FinanceCategory category);

  Future<DataState<void>> deleteCategory(String uid, String categoryId);

  Future<DataState<void>> saveWallet(String uid, FinanceWallet wallet);

  Future<DataState<void>> deleteWallet(String uid, String walletId);

  Future<DataState<void>> saveMovement(String uid, FinanceMovement movement);

  Future<DataState<void>> deleteMovement(String uid, String movementId);

  /// Sets or clears (null) the receipt path of a movement.
  Future<DataState<void>> setReceiptPath(
    String uid,
    String movementId,
    String? receiptPath,
  );
}

/// Receipt images in Firebase Storage.
abstract class FinanceReceiptRepository {
  /// Uploads the image at [localPath] and returns its Storage path.
  Future<DataState<String>> upload({
    required String uid,
    required String movementId,
    required String localPath,
  });

  Future<DataState<String>> downloadUrl(String receiptPath);

  Future<DataState<void>> delete(String receiptPath);
}
