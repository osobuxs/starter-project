import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_summary_calculator.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_cubit.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_state.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/pages/finance_movement_form_page.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/pages/finance_movements_tab.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/pages/finance_settings_page.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/pages/finance_summary_tab.dart';

import '../support/finance_fakes.dart';

/// Starts the cubit over seeded data, outside the fake clock so Firestore
/// streams deliver.
Future<FinanzasCubit> _readyCubit(
  WidgetTester tester,
  FinanceTestHarness harness,
) async {
  late FinanzasCubit cubit;
  await tester.runAsync(() async {
    cubit = harness.cubit()..start();
    await Future<void>.delayed(const Duration(milliseconds: 30));
  });
  expect(cubit.state.status, FinanzasStatus.ready);
  return cubit;
}

Future<void> _flush(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 30)),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);

Widget _host(FinanzasCubit cubit, Widget child) => BlocProvider.value(
  value: cubit,
  child: MaterialApp(home: Scaffold(body: child)),
);

void main() {
  late FinanceTestHarness harness;

  setUp(() => harness = FinanceTestHarness());

  group('movement form', () {
    Future<FinanzasCubit> openForm(
      WidgetTester tester, {
      FinanceMovementType type = FinanceMovementType.expense,
      List<bool?>? results,
    }) async {
      await tester.runAsync(() async {
        await harness.addCategory('kiosco', 'Kiosco');
        await harness.addCategory(
          'sueldo',
          'Sueldo',
          type: FinanceMovementType.income,
        );
        await harness.addWallet('mp', 'Mercado Pago');
      });
      final cubit = await _readyCubit(tester, harness);
      await tester.pumpWidget(
        _host(
          cubit,
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                final saved = await FinanceMovementFormPage.open(
                  context,
                  type: type,
                );
                results?.add(saved);
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      return cubit;
    }

    testWidgets('formats the amount with thousands and two decimals', (
      tester,
    ) async {
      final cubit = await openForm(tester);
      await tester.enterText(
        find.byKey(const Key('finance_amount')),
        '1234567',
      );
      await tester.pump();
      expect(find.text('1.234.567'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('finance_amount')),
        '-12,345',
      );
      await tester.pump();
      expect(find.text('12,34'), findsOneWidget);

      // Leaving the field completes the cents.
      await tester.tap(find.byKey(const Key('finance_description')));
      await tester.pump();
      expect(find.text('12,34'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('finance_amount')), '1500');
      await tester.tap(find.byKey(const Key('finance_description')));
      await tester.pump();
      expect(find.text('1.500,00'), findsOneWidget);
      await tester.runAsync(cubit.close);
    });

    testWidgets('shows the errors of required fields', (tester) async {
      final cubit = await openForm(tester);
      await _scrollTo(tester, find.byKey(const Key('finance_save')));
      await tester.tap(find.byKey(const Key('finance_save')));
      await tester.pumpAndSettle();
      expect(find.text('Ingresá un monto.'), findsOneWidget);
      expect(find.text('Elegí una categoría.'), findsOneWidget);
      expect(find.text('Ingresá una descripción.'), findsOneWidget);
      expect(find.text('Elegí el medio de pago.'), findsOneWidget);
      expect(cubit.state.movements, isEmpty);
      await tester.runAsync(cubit.close);
    });

    testWidgets('the wallet is only asked for transfers', (tester) async {
      final cubit = await openForm(tester);
      expect(find.byKey(const Key('finance_wallet')), findsNothing);
      await tester.ensureVisible(find.text('Transferencia'));
      await tester.tap(find.text('Transferencia'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('finance_wallet')), findsOneWidget);
      await tester.tap(find.text('Débito'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('finance_wallet')), findsOneWidget);
      await tester.tap(find.text('Efectivo'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('finance_wallet')), findsNothing);
      await tester.runAsync(cubit.close);
    });

    testWidgets('unchecking "use current date" shows date and time pickers', (
      tester,
    ) async {
      final cubit = await openForm(tester);
      expect(find.byKey(const Key('finance_pick_date')), findsNothing);
      await tester.tap(find.byKey(const Key('finance_use_now')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('finance_pick_date')), findsOneWidget);
      expect(find.byKey(const Key('finance_pick_time')), findsOneWidget);
      await tester.runAsync(cubit.close);
    });

    testWidgets('saves a cash expense and closes', (tester) async {
      final results = <bool?>[];
      final cubit = await openForm(tester, results: results);
      await tester.enterText(find.byKey(const Key('finance_amount')), '2500,5');
      await tester.tap(find.byKey(const Key('finance_category')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kiosco').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('finance_description')),
        'Puchos',
      );
      await tester.ensureVisible(find.text('Efectivo'));
      await tester.tap(find.text('Efectivo'));
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.byKey(const Key('finance_save')));
      await tester.tap(find.byKey(const Key('finance_save')));
      await _flush(tester);

      expect(results, [true]);
      final movement = cubit.state.movements.single;
      expect(movement.amountCents, 250050);
      expect(movement.categoryId, 'kiosco');
      expect(movement.paymentMethod, FinancePaymentMethod.cash);
      await tester.runAsync(cubit.close);
    });

    testWidgets('saves an expense with cashback and keeps the net amount', (
      tester,
    ) async {
      final results = <bool?>[];
      final cubit = await openForm(tester, results: results);
      await tester.enterText(find.byKey(const Key('finance_amount')), '100000');
      await tester.tap(find.byKey(const Key('finance_category')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kiosco').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('finance_description')),
        'Juntada',
      );
      await tester.ensureVisible(find.text('Efectivo'));
      await tester.tap(find.text('Efectivo'));
      await tester.pumpAndSettle();

      // Off by default: no reimbursement fields.
      expect(
        find.byKey(const Key('finance_reimbursement_person_0')),
        findsNothing,
      );
      await _scrollTo(tester, find.byKey(const Key('finance_cashback')));
      await tester.tap(find.byKey(const Key('finance_cashback')));
      await tester.pumpAndSettle();

      // Person and amount are required once the box is on.
      await _scrollTo(tester, find.byKey(const Key('finance_save')));
      await tester.tap(find.byKey(const Key('finance_save')));
      await tester.pumpAndSettle();
      expect(find.text('Ingresá quién te pagó.'), findsOneWidget);
      expect(cubit.state.movements, isEmpty);

      for (final (i, name) in ['Ana', 'Beto', 'Caro'].indexed) {
        if (i > 0) {
          await _scrollTo(
            tester,
            find.byKey(const Key('finance_add_reimbursement')),
          );
          await tester.tap(find.byKey(const Key('finance_add_reimbursement')));
          await tester.pumpAndSettle();
        }
        await _scrollTo(
          tester,
          find.byKey(Key('finance_reimbursement_amount_$i')),
        );
        await tester.enterText(
          find.byKey(Key('finance_reimbursement_person_$i')),
          name,
        );
        await tester.enterText(
          find.byKey(Key('finance_reimbursement_amount_$i')),
          '25000',
        );
        await tester.pump();
      }
      await _scrollTo(tester, find.byKey(const Key('finance_cashback_net')));
      expect(find.textContaining('gastaste \$ 25.000,00'), findsOneWidget);

      await _scrollTo(tester, find.byKey(const Key('finance_save')));
      await tester.tap(find.byKey(const Key('finance_save')));
      await _flush(tester);

      expect(results, [true]);
      final movement = cubit.state.movements.single;
      expect(movement.amountCents, 10000000);
      expect(movement.reimbursements.map((r) => r.person), [
        'Ana',
        'Beto',
        'Caro',
      ]);
      expect(movement.netCents, 2500000);
      await tester.runAsync(cubit.close);
    });

    testWidgets('incomes have no payment fields', (tester) async {
      final cubit = await openForm(tester, type: FinanceMovementType.income);
      expect(find.text('Medio de pago'), findsNothing);
      expect(find.byKey(const Key('finance_recipient')), findsNothing);
      expect(find.text('Comprobante (opcional)'), findsNothing);
      await tester.runAsync(cubit.close);
    });
  });

  group('movements tab', () {
    testWidgets('lists the movements of the current month with the total', (
      tester,
    ) async {
      final now = DateTime.now();
      await tester.runAsync(() async {
        await harness.addCategory('kiosco', 'Kiosco');
        await harness.addMovement(
          'm1',
          cents: 10050,
          categoryId: 'kiosco',
          at: now.subtract(const Duration(minutes: 5)),
          description: 'Chicles',
        );
        await harness.addMovement(
          'm2',
          cents: 20000,
          categoryId: 'borrada',
          at: now.subtract(const Duration(minutes: 1)),
          description: 'Gaseosa',
        );
        await harness.addMovement(
          'old',
          cents: 99900,
          categoryId: 'kiosco',
          at: DateTime(now.year - 1, now.month, 1),
          description: 'Año pasado',
        );
      });
      final cubit = await _readyCubit(tester, harness);
      await tester.pumpWidget(
        _host(
          cubit,
          const FinanceMovementsTab(type: FinanceMovementType.expense),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chicles'), findsOneWidget);
      expect(find.text('Gaseosa'), findsOneWidget);
      expect(find.text('Año pasado'), findsNothing);
      expect(find.textContaining(uncategorizedLabel), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('finance_list_total'))).data,
        r'$ 300,50',
      );

      await tester.tap(find.text('Todo'));
      await tester.pumpAndSettle();
      expect(find.text('Año pasado'), findsOneWidget);
      await tester.runAsync(cubit.close);
    });

    testWidgets('without categories it offers to create the first one', (
      tester,
    ) async {
      final cubit = await _readyCubit(tester, harness);
      await tester.pumpWidget(
        _host(
          cubit,
          const FinanceMovementsTab(type: FinanceMovementType.income),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Crear categoría'), findsOneWidget);

      await tester.tap(find.text('Crear categoría'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('finance_category_name')),
        'Sueldo',
      );
      await tester.tap(find.text('Guardar'));
      await _flush(tester);
      expect(
        cubit.state.categoriesOf(FinanceMovementType.income).single.name,
        'Sueldo',
      );
      await tester.runAsync(cubit.close);
    });
  });

  group('summary tab', () {
    testWidgets('shows totals, balance and exports the current view', (
      tester,
    ) async {
      final now = DateTime.now();
      final exported = <FinanceSummary>[];
      await tester.runAsync(() async {
        await harness.addCategory(
          'sueldo',
          'Sueldo',
          type: FinanceMovementType.income,
        );
        await harness.addCategory('alquiler', 'Alquiler');
        await harness.addWallet('mp', 'Mercado Pago');
        await harness.addMovement(
          'i1',
          type: FinanceMovementType.income,
          cents: 100000000,
          categoryId: 'sueldo',
          at: now.subtract(const Duration(minutes: 10)),
        );
        await harness.addMovement(
          'e1',
          cents: 30000000,
          categoryId: 'alquiler',
          at: now.subtract(const Duration(minutes: 5)),
          method: FinancePaymentMethod.transfer,
          walletId: 'mp',
        );
      });
      final cubit = await _readyCubit(tester, harness);
      await tester.pumpWidget(
        _host(
          cubit,
          FinanceSummaryTab(
            exporter: (summary, _) async => exported.add(summary),
          ),
        ),
      );
      await tester.pumpAndSettle();

      String textOf(String key) =>
          tester.widget<Text>(find.byKey(Key(key))).data!;
      expect(textOf('finance_total_income'), r'$ 1.000.000,00');
      expect(textOf('finance_total_expense'), r'$ 300.000,00');
      expect(textOf('finance_balance'), r'$ 700.000,00');
      await tester.tap(find.byIcon(Icons.bar_chart));
      await tester.pumpAndSettle();

      await _scrollTo(tester, find.text('Mercado Pago'));
      expect(find.text('Mercado Pago'), findsOneWidget);

      await _scrollTo(tester, find.byKey(const Key('finance_export')));
      await tester.tap(find.byKey(const Key('finance_export')));
      await tester.pumpAndSettle();
      expect(exported.single.totals.balanceCents, 70000000);
      await tester.runAsync(cubit.close);
    });
  });

  group('settings', () {
    testWidgets('lists categories with their month total and wallets', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await harness.addCategory('kiosco', 'Kiosco');
        await harness.addWallet('mp', 'Mercado Pago');
        await harness.addMovement(
          'm1',
          cents: 12345,
          categoryId: 'kiosco',
          at: DateTime.now().subtract(const Duration(minutes: 1)),
        );
      });
      final cubit = await _readyCubit(tester, harness);
      await tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: const MaterialApp(home: FinanceSettingsPage(initialTab: 1)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kiosco'), findsOneWidget);
      expect(find.textContaining(r'Este mes: $ 123,45'), findsOneWidget);

      await tester.tap(find.text('Billeteras'));
      await tester.pumpAndSettle();
      expect(find.text('Mercado Pago'), findsOneWidget);
      await tester.runAsync(cubit.close);
    });
  });
}
