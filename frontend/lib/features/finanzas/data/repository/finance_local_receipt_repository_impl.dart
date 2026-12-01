import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/repository/finance_repository.dart';

/// Keeps receipt images in the app's documents folder
/// (`finance_receipts/{movementId}.jpg`), which survives app restarts and
/// updates and is removed only when the app is uninstalled.
class FinanceLocalReceiptRepositoryImpl
    implements FinanceLocalReceiptRepository {
  final Future<Directory> Function() _baseDirectory;

  FinanceLocalReceiptRepositoryImpl({
    Future<Directory> Function()? baseDirectory,
  }) : _baseDirectory = baseDirectory ?? getApplicationDocumentsDirectory;

  Future<Directory> _folder() async {
    final base = await _baseDirectory();
    final folder = Directory('${base.path}/finance_receipts');
    if (!await folder.exists()) await folder.create(recursive: true);
    return folder;
  }

  Future<File> _fileFor(String movementId) async =>
      File('${(await _folder()).path}/$movementId.jpg');

  @override
  Future<String> save(String movementId, String sourcePath) async {
    final target = await _fileFor(movementId);
    final copied = await File(sourcePath).copy(target.path);
    return copied.path;
  }

  @override
  Future<String?> find(String movementId) async {
    final file = await _fileFor(movementId);
    return await file.exists() ? file.path : null;
  }

  @override
  Future<void> delete(String movementId) async {
    final file = await _fileFor(movementId);
    if (await file.exists()) await file.delete();
  }
}
