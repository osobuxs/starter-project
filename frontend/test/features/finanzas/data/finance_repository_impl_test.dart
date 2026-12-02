import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/core/resources/data_state.dart';
import 'package:news_app_clean_architecture/features/finanzas/data/repository/finance_repository_impl.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_category.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_movement.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_wallet.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FinanceRepositoryImpl repository;
  final at = DateTime(2026, 11, 20, 14, 30);

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = FinanceRepositoryImpl(firestore);
  });

  FinanceMovement expense({
    String id = 'm1',
    FinancePaymentMethod method = FinancePaymentMethod.transfer,
    String? walletId = 'w1',
  }) => FinanceMovement(
    id: id,
    type: FinanceMovementType.expense,
    amountCents: 123456,
    categoryId: 'c1',
    description: '  Alquiler noviembre  ',
    occurredAt: at,
    createdAt: at,
    updatedAt: at,
    paymentMethod: method,
    walletId: walletId,
    recipient: ' Juan ',
  );

  test('stores data under users/{uid} with the documented schema', () async {
    await repository.saveMovement('u1', expense());

    final doc = await firestore.doc('users/u1/finance_movements/m1').get();
    final data = doc.data()!;
    expect(data['type'], 'expense');
    expect(data['amountCents'], 123456);
    expect(data['description'], 'Alquiler noviembre');
    expect(data['paymentMethod'], 'transfer');
    expect(data['walletId'], 'w1');
    expect(data['recipient'], 'Juan');
    expect(data['receiptPath'], isNull);
  });

  test('cash expenses never keep a wallet', () async {
    await repository.saveMovement(
      'u1',
      expense(method: FinancePaymentMethod.cash, walletId: 'w1'),
    );
    final data = (await firestore.doc('users/u1/finance_movements/m1').get())
        .data()!;
    expect(data['paymentMethod'], 'cash');
    expect(data['walletId'], isNull);
  });

  test('incomes are written without payment fields', () async {
    await repository.saveMovement(
      'u1',
      FinanceMovement(
        id: 'i1',
        type: FinanceMovementType.income,
        amountCents: 5000000,
        categoryId: 'sueldo',
        description: 'Sueldo',
        occurredAt: at,
        createdAt: at,
        updatedAt: at,
      ),
    );
    final data = (await firestore.doc('users/u1/finance_movements/i1').get())
        .data()!;
    expect(data.containsKey('paymentMethod'), isFalse);
    expect(data.containsKey('walletId'), isFalse);
  });

  test('watchMovements round-trips and orders newest first', () async {
    await repository.saveMovement('u1', expense(id: 'old'));
    await repository.saveMovement(
      'u1',
      expense(id: 'new').copyWith(occurredAt: at.add(const Duration(days: 1))),
    );

    final state = await repository.watchMovements('u1').first;
    final movements = (state as DataSuccess).data!;
    expect(movements.map((m) => m.id), ['new', 'old']);
    expect(movements.last.occurredAt, at);
    expect(movements.last.recipient, 'Juan');
  });

  test('each user only sees their own data', () async {
    await repository.saveMovement('u1', expense());
    final other = await repository.watchMovements('u2').first;
    expect((other as DataSuccess).data, isEmpty);
  });

  test('categories store a normalized name key and sort by it', () async {
    await repository.saveCategory(
      'u1',
      FinanceCategory(
        id: 'b',
        name: 'Kiósco',
        type: FinanceMovementType.expense,
        colorValue: 0xFF2196F3,
        createdAt: at,
      ),
    );
    await repository.saveCategory(
      'u1',
      FinanceCategory(
        id: 'a',
        name: 'Alquiler',
        type: FinanceMovementType.expense,
        colorValue: 0xFFF44336,
        createdAt: at,
      ),
    );
    final data = (await firestore.doc('users/u1/finance_categories/b').get())
        .data()!;
    expect(data['nameKey'], 'kiosco');

    final state = await repository.watchCategories('u1').first;
    final categories = (state as DataSuccess<List<FinanceCategory>>).data!;
    expect(categories.map((c) => c.name), ['Alquiler', 'Kiósco']);
    expect(categories.last.colorValue, 0xFF2196F3);
  });

  test('wallets save, rename and delete', () async {
    final wallet = FinanceWallet(id: 'w1', name: 'Ualá', createdAt: at);
    await repository.saveWallet('u1', wallet);
    await repository.saveWallet('u1', wallet.copyWith(name: 'Mercado Pago'));
    var state = await repository.watchWallets('u1').first;
    expect(
      (state as DataSuccess<List<FinanceWallet>>).data!.single.name,
      'Mercado Pago',
    );

    await repository.deleteWallet('u1', 'w1');
    state = await repository.watchWallets('u1').first;
    expect((state as DataSuccess<List<FinanceWallet>>).data, isEmpty);
  });

  test('setReceiptPath sets and clears the receipt', () async {
    await repository.saveMovement('u1', expense());
    await repository.setReceiptPath(
      'u1',
      'm1',
      'users/u1/finance_receipts/m1.jpg',
    );
    var data = (await firestore.doc('users/u1/finance_movements/m1').get())
        .data()!;
    expect(data['receiptPath'], 'users/u1/finance_receipts/m1.jpg');

    await repository.setReceiptPath('u1', 'm1', null);
    data = (await firestore.doc('users/u1/finance_movements/m1').get()).data()!;
    expect(data['receiptPath'], isNull);
  });

  test('deleteMovement removes the document', () async {
    await repository.saveMovement('u1', expense());
    final result = await repository.deleteMovement('u1', 'm1');
    expect(result, isA<DataSuccess>());
    final doc = await firestore.doc('users/u1/finance_movements/m1').get();
    expect(doc.exists, isFalse);
  });

  test('stores reimbursements and reads them back', () async {
    await repository.saveMovement(
      'u1',
      expense().copyWith(
        reimbursements: const [
          FinanceReimbursement(person: ' Ana ', amountCents: 50000),
        ],
      ),
    );
    final data = (await firestore.doc('users/u1/finance_movements/m1').get())
        .data()!;
    expect(data['reimbursements'], [
      {'person': 'Ana', 'amountCents': 50000},
    ]);

    final movement = (await repository.watchMovements('u1').first).data!.single;
    expect(movement.reimbursements, const [
      FinanceReimbursement(person: 'Ana', amountCents: 50000),
    ]);
    expect(movement.netCents, 123456 - 50000);
  });

  test('expenses without reimbursements do not write the field', () async {
    await repository.saveMovement('u1', expense());
    final data = (await firestore.doc('users/u1/finance_movements/m1').get())
        .data()!;
    expect(data.containsKey('reimbursements'), isFalse);
  });
}
