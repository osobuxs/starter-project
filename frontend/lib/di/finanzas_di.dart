import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:news_app_clean_architecture/features/finanzas/data/repository/finance_local_receipt_repository_impl.dart';
import 'package:news_app_clean_architecture/features/finanzas/data/repository/finance_receipt_repository_impl.dart';
import 'package:news_app_clean_architecture/features/finanzas/data/repository/finance_repository_impl.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/repository/finance_repository.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_cubit.dart';

void registerFinanzasDependencies(GetIt sl) {
  sl.registerLazySingleton<FinanceRepository>(
    () => FinanceRepositoryImpl(sl<FirebaseFirestore>()),
  );
  sl.registerLazySingleton<FinanceReceiptRepository>(
    () => FinanceReceiptRepositoryImpl(sl<FirebaseStorage>()),
  );
  sl.registerLazySingleton<FinanceLocalReceiptRepository>(
    () => FinanceLocalReceiptRepositoryImpl(),
  );
  sl.registerFactory(
    () => FinanzasCubit(
      sl<FinanceRepository>(),
      sl<FinanceReceiptRepository>(),
      sl<FinanceLocalReceiptRepository>(),
      sl<FirebaseAuth>(),
    ),
  );
}
