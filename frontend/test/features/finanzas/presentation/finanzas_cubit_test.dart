import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_cubit.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_state.dart';

import '../support/finance_fakes.dart';

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  final now = DateTime(2026, 11, 29, 12);
  late FinanceTestHarness harness;
  late FinanzasCubit cubit;

  setUp(() async {
    harness = FinanceTestHarness();
    await harness.addCategory('kiosco', 'Kiosco');
    await harness.addCategory('sueldo', 'Sueldo', type: FinanceMovementType.income);
    await harness.addWallet('mp', 'Mercado Pago');
    cubit = harness.cubit(now: () => now)..start();
    await _settle();
  });

  tearDown(() => cubit.close());

  FinanceMovementDraft expenseDraft({
    int? cents = 150000,
    FinancePaymentMethod? method = FinancePaymentMethod.cash,
    String? walletId,
    String? recipient,
    DateTime? occurredAt,
  }) =>
      FinanceMovementDraft(
        type: FinanceMovementType.expense,
        amountCents: cents,
        categoryId: 'kiosco',
        description: ' Puchos ',
        occurredAt: occurredAt,
        paymentMethod: method,
        walletId: walletId,
        recipient: recipient,
      );

  test('loads categories, wallets and movements of the user', () {
    expect(cubit.state.status, FinanzasStatus.ready);
    expect(cubit.state.categories.map((c) => c.name), ['Kiosco', 'Sueldo']);
    expect(cubit.state.wallets.single.name, 'Mercado Pago');
    expect(cubit.state.movements, isEmpty);
  });

  test('without a signed-in user it shows an error', () async {
    final anonymous = FinanceTestHarness(uid: null).cubit()..start();
    expect(anonymous.state.status, FinanzasStatus.error);
    await anonymous.close();
  });

  group('categories and wallets', () {
    test('rejects duplicated names ignoring case and accents', () {
      final result = cubit.saveCategory(
        name: 'kiósco',
        type: FinanceMovementType.expense,
        colorValue: 0xFFE53935,
      );
      expect(result.error, isNotNull);
      expect(result.item, isNull);
    });

    test('the same name is allowed for the other type', () async {
      final result = cubit.saveCategory(
        name: 'Kiosco',
        type: FinanceMovementType.income,
        colorValue: 0xFFE53935,
      );
      expect(result.error, isNull);
      await _settle();
      expect(cubit.state.categoriesOf(FinanceMovementType.income), hasLength(2));
    });

    test('creates and renames a wallet', () async {
      final created = cubit.saveWallet(name: '  Ualá ');
      expect(created.item!.name, 'Ualá');
      await _settle();
      cubit.saveWallet(id: created.item!.id, name: 'Brubank');
      await _settle();
      expect(cubit.state.wallets.map((w) => w.name), ['Brubank', 'Mercado Pago']);
    });

    test('deleting a category keeps its movements', () async {
      expect(cubit.saveMovement(expenseDraft()), isNull);
      await _settle();
      cubit.deleteCategory('kiosco');
      await _settle();
      expect(cubit.state.categoryById('kiosco'), isNull);
      expect(cubit.state.movements.single.categoryId, 'kiosco');
    });
  });

  group('saveMovement', () {
    test('validates amount, wallet and future dates', () {
      expect(cubit.saveMovement(expenseDraft(cents: 0)), isNotNull);
      expect(cubit.saveMovement(expenseDraft(cents: null)), isNotNull);
      expect(cubit.saveMovement(expenseDraft(method: null)), isNotNull);
      expect(
        cubit.saveMovement(
          expenseDraft(method: FinancePaymentMethod.transfer),
        ),
        isNotNull,
      );
      expect(
        cubit.saveMovement(
          expenseDraft(occurredAt: now.add(const Duration(hours: 1))),
        ),
        isNotNull,
      );
    });

    test('saves right away using now when no date is given', () async {
      expect(cubit.saveMovement(expenseDraft(recipient: ' Pepe ')), isNull);
      await _settle();
      final movement = cubit.state.movements.single;
      expect(movement.amountCents, 150000);
      expect(movement.description, 'Puchos');
      expect(movement.occurredAt, now);
      expect(movement.recipient, 'Pepe');
      expect(movement.walletId, isNull);
    });

    test('transfers keep their wallet, cash drops it', () async {
      cubit.saveMovement(
        expenseDraft(method: FinancePaymentMethod.transfer, walletId: 'mp'),
      );
      await _settle();
      final movement = cubit.state.movements.single;
      expect(movement.walletId, 'mp');

      cubit.saveMovement(
        expenseDraft(method: FinancePaymentMethod.cash, walletId: 'mp'),
        id: movement.id,
      );
      await _settle();
      final edited = cubit.state.movements.single;
      expect(edited.paymentMethod, FinancePaymentMethod.cash);
      expect(edited.walletId, isNull);
      expect(edited.createdAt, movement.createdAt);
    });

    test('incomes never store payment fields', () async {
      cubit.saveMovement(
        const FinanceMovementDraft(
          type: FinanceMovementType.income,
          amountCents: 5000000,
          categoryId: 'sueldo',
          description: 'Sueldo',
          paymentMethod: FinancePaymentMethod.transfer,
          walletId: 'mp',
        ),
      );
      await _settle();
      final income = cubit.state.movements.single;
      expect(income.paymentMethod, isNull);
      expect(income.walletId, isNull);
    });
  });

  group('receipts', () {
    test('uploads in the background and links the path', () async {
      cubit.saveMovement(expenseDraft(), newReceiptPath: 'C:/tmp/ticket.jpg');
      await _settle();
      final movement = cubit.state.movements.single;
      expect(harness.receipts.uploads, ['C:/tmp/ticket.jpg']);
      expect(movement.receiptPath,
          'users/$testUid/finance_receipts/${movement.id}.jpg');
      expect(cubit.state.uploadingReceiptIds, isEmpty);
    });

    test('a failed upload keeps the movement and reports it', () async {
      harness.receipts.failUpload = true;
      cubit.saveMovement(expenseDraft(), newReceiptPath: 'C:/tmp/ticket.jpg');
      await _settle();
      expect(cubit.state.movements.single.receiptPath, isNull);
      expect(cubit.state.feedback?.isError, isTrue);
    });

    test('deleting a movement deletes its receipt', () async {
      cubit.saveMovement(expenseDraft(), newReceiptPath: 'C:/tmp/ticket.jpg');
      await _settle();
      final movement = cubit.state.movements.single;
      cubit.deleteMovement(movement.id);
      await _settle();
      expect(cubit.state.movements, isEmpty);
      expect(harness.receipts.deleted, [movement.receiptPath]);
    });

    test('removing the receipt clears it and deletes the file', () async {
      cubit.saveMovement(expenseDraft(), newReceiptPath: 'C:/tmp/ticket.jpg');
      await _settle();
      final movement = cubit.state.movements.single;
      cubit.saveMovement(expenseDraft(), id: movement.id, removeReceipt: true);
      await _settle();
      expect(cubit.state.movements.single.receiptPath, isNull);
      expect(harness.receipts.deleted, [movement.receiptPath]);
    });
  });
}
