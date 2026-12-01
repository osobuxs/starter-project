import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_cubit.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_state.dart';

import '../support/finance_fakes.dart';

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  final now = DateTime(2026, 11, 29, 12);
  late FinanceTestHarness harness;
  late FinanzasCubit cubit;

  setUp(() async {
    harness = FinanceTestHarness();
    await harness.addCategory('kiosco', 'Kiosco');
    await harness.addCategory(
      'sueldo',
      'Sueldo',
      type: FinanceMovementType.income,
    );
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
  }) => FinanceMovementDraft(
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
      expect(
        cubit.state.categoriesOf(FinanceMovementType.income),
        hasLength(2),
      );
    });

    test('creates and renames a wallet', () async {
      final created = cubit.saveWallet(name: '  Ualá ');
      expect(created.item!.name, 'Ualá');
      await _settle();
      cubit.saveWallet(id: created.item!.id, name: 'Brubank');
      await _settle();
      expect(cubit.state.wallets.map((w) => w.name), [
        'Brubank',
        'Mercado Pago',
      ]);
    });

    test('deleting a category keeps its movements', () async {
      expect(await cubit.saveMovement(expenseDraft()), isNull);
      await _settle();
      cubit.deleteCategory('kiosco');
      await _settle();
      expect(cubit.state.categoryById('kiosco'), isNull);
      expect(cubit.state.movements.single.categoryId, 'kiosco');
    });
  });

  group('saveMovement', () {
    test('validates amount, wallet and future dates', () async {
      expect(await cubit.saveMovement(expenseDraft(cents: 0)), isNotNull);
      expect(await cubit.saveMovement(expenseDraft(cents: null)), isNotNull);
      expect(await cubit.saveMovement(expenseDraft(method: null)), isNotNull);
      expect(
        await cubit.saveMovement(
          expenseDraft(method: FinancePaymentMethod.transfer),
        ),
        isNotNull,
      );
      expect(
        await cubit.saveMovement(
          expenseDraft(occurredAt: now.add(const Duration(hours: 1))),
        ),
        isNotNull,
      );
    });

    test('saves right away using now when no date is given', () async {
      expect(
        await cubit.saveMovement(expenseDraft(recipient: ' Pepe ')),
        isNull,
      );
      await _settle();
      final movement = cubit.state.movements.single;
      expect(movement.amountCents, 150000);
      expect(movement.description, 'Puchos');
      expect(movement.occurredAt, now);
      expect(movement.recipient, 'Pepe');
      expect(movement.walletId, isNull);
    });

    test('transfers keep their wallet, cash drops it', () async {
      await cubit.saveMovement(
        expenseDraft(method: FinancePaymentMethod.transfer, walletId: 'mp'),
      );
      await _settle();
      final movement = cubit.state.movements.single;
      expect(movement.walletId, 'mp');

      await cubit.saveMovement(
        expenseDraft(method: FinancePaymentMethod.cash, walletId: 'mp'),
        id: movement.id,
      );
      await _settle();
      final edited = cubit.state.movements.single;
      expect(edited.paymentMethod, FinancePaymentMethod.cash);
      expect(edited.walletId, isNull);
      expect(edited.createdAt, movement.createdAt);
    });

    test('debit requires and keeps its wallet', () async {
      expect(
        await cubit.saveMovement(
          expenseDraft(method: FinancePaymentMethod.debit),
        ),
        isNotNull,
      );
      expect(
        await cubit.saveMovement(
          expenseDraft(method: FinancePaymentMethod.debit, walletId: 'mp'),
        ),
        isNull,
      );
      await _settle();
      final movement = cubit.state.movements.single;
      expect(movement.paymentMethod, FinancePaymentMethod.debit);
      expect(movement.walletId, 'mp');
    });

    test('incomes never store payment fields', () async {
      await cubit.saveMovement(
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
    const picked = 'C:/tmp/ticket.jpg';

    test('a new receipt is kept on the phone and flagged as pending', () async {
      expect(
        await cubit.saveMovement(expenseDraft(), newReceiptPath: picked),
        isNull,
      );
      await _settle();
      final movement = cubit.state.movements.single;
      expect(movement.receiptPending, isTrue);
      expect(movement.hasReceipt, isTrue);
      expect(movement.receiptPath, isNull);
      expect(harness.localReceipts.files[movement.id], picked);
      expect(harness.receipts.uploads, isEmpty);
      expect(cubit.pendingReceiptCount, 1);
      expect(await cubit.localReceiptPath(movement.id), isNotNull);
    });

    test('editing without touching the receipt keeps it pending', () async {
      await cubit.saveMovement(expenseDraft(), newReceiptPath: picked);
      await _settle();
      final movement = cubit.state.movements.single;
      await cubit.saveMovement(expenseDraft(cents: 99), id: movement.id);
      await _settle();
      final edited = cubit.state.movements.single;
      expect(edited.amountCents, 99);
      expect(edited.receiptPending, isTrue);
      expect(harness.localReceipts.files, contains(movement.id));
    });

    test('a failure saving the image locally stops the save', () async {
      harness.localReceipts.failSave = true;
      expect(
        await cubit.saveMovement(expenseDraft(), newReceiptPath: picked),
        isNotNull,
      );
      await _settle();
      expect(cubit.state.movements, isEmpty);
    });

    test(
      'uploadPendingReceipts uploads, links and clears the local copy',
      () async {
        await cubit.saveMovement(expenseDraft(), newReceiptPath: picked);
        await _settle();
        final movement = cubit.state.movements.single;

        final result = await cubit.uploadPendingReceipts();
        await _settle();
        expect(result, (uploaded: 1, failed: 0));
        final synced = cubit.state.movements.single;
        expect(synced.receiptPending, isFalse);
        expect(
          synced.receiptPath,
          'users/$testUid/finance_receipts/${movement.id}.jpg',
        );
        expect(harness.localReceipts.files, isEmpty);
        expect(cubit.state.uploadingReceiptIds, isEmpty);
      },
    );

    test('a failed upload keeps the receipt pending on the phone', () async {
      harness.receipts.failUpload = true;
      await cubit.saveMovement(expenseDraft(), newReceiptPath: picked);
      await _settle();
      final result = await cubit.uploadPendingReceipts();
      await _settle();
      expect(result, (uploaded: 0, failed: 1));
      final movement = cubit.state.movements.single;
      expect(movement.receiptPending, isTrue);
      expect(harness.localReceipts.files, contains(movement.id));
    });

    test('removing the receipt clears the flag and the local file', () async {
      await cubit.saveMovement(expenseDraft(), newReceiptPath: picked);
      await _settle();
      final movement = cubit.state.movements.single;
      await cubit.saveMovement(
        expenseDraft(),
        id: movement.id,
        removeReceipt: true,
      );
      await _settle();
      expect(cubit.state.movements.single.hasReceipt, isFalse);
      expect(harness.localReceipts.files, isEmpty);
    });

    test(
      'deleting a movement deletes its local and uploaded receipt',
      () async {
        await cubit.saveMovement(expenseDraft(), newReceiptPath: picked);
        await _settle();
        await cubit.uploadPendingReceipts();
        await _settle();
        final movement = cubit.state.movements.single;
        cubit.deleteMovement(movement.id);
        await _settle();
        expect(cubit.state.movements, isEmpty);
        expect(harness.receipts.deleted, [movement.receiptPath]);
      },
    );
  });
}
