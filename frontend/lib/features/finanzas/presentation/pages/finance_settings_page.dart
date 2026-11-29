import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:news_app_clean_architecture/core/widgets/app_dialogs.dart';
import 'package:news_app_clean_architecture/core/widgets/app_state_views.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_period.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_money.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_summary_calculator.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_cubit.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_state.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/widgets/finance_editor_dialogs.dart';

/// Gear screen: income categories, expense categories and wallets.
class FinanceSettingsPage extends StatelessWidget {
  /// 0 = income categories, 1 = expense categories, 2 = wallets.
  final int initialTab;
  final DateTime Function() now;

  const FinanceSettingsPage({
    super.key,
    this.initialTab = 0,
    this.now = DateTime.now,
  });

  static Future<void> open(BuildContext context, {int initialTab = 0}) {
    final cubit = context.read<FinanzasCubit>();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: FinanceSettingsPage(initialTab: initialTab),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      initialIndex: initialTab,
      child: Builder(
        builder: (context) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Configuración'),
              bottom: const TabBar(
                isScrollable: true,
                tabs: [
                  Tab(text: 'Categorías de ingreso'),
                  Tab(text: 'Categorías de egreso'),
                  Tab(text: 'Billeteras'),
                ],
              ),
            ),
            floatingActionButton: FloatingActionButton(
              tooltip: 'Agregar',
              onPressed: () {
                final tab = DefaultTabController.of(context).index;
                if (tab == 2) {
                  showWalletEditor(context);
                } else {
                  showCategoryEditor(
                    context,
                    type: tab == 0
                        ? FinanceMovementType.income
                        : FinanceMovementType.expense,
                  );
                }
              },
              child: const Icon(Icons.add),
            ),
            body: TabBarView(
              children: [
                _CategoriesList(type: FinanceMovementType.income, now: now),
                _CategoriesList(type: FinanceMovementType.expense, now: now),
                const _WalletsList(),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CategoriesList extends StatelessWidget {
  final FinanceMovementType type;
  final DateTime Function() now;

  const _CategoriesList({required this.type, required this.now});

  Future<void> _delete(BuildContext context, String id, String name) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Borrar categoría',
      message:
          'Se va a borrar "$name". Sus movimientos no se borran: '
          'van a quedar como "$uncategorizedLabel".',
      confirmLabel: 'Borrar',
      isDestructive: true,
    );
    if (confirmed && context.mounted) {
      context.read<FinanzasCubit>().deleteCategory(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FinanzasCubit, FinanzasState>(
      builder: (context, state) {
        final categories = state.categoriesOf(type);
        if (categories.isEmpty) {
          return AppCenteredMessageState(
            icon: Icons.label_outline,
            title: 'Todavía no tenés categorías',
            message: 'Creá la primera con el botón +.',
          );
        }
        final month = FinancePeriod.currentMonth(now());
        final ofType = state.movements.where((m) => m.type == type).toList();
        final monthMovements = FinanceSummaryCalculator.filter(
          ofType,
          period: month,
        );

        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 88),
          itemCount: categories.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final category = categories[index];
            final count = ofType
                .where((m) => m.categoryId == category.id)
                .length;
            final monthTotal = FinanceSummaryCalculator.total(
              monthMovements.where((m) => m.categoryId == category.id),
            );
            return ListTile(
              leading: CircleAvatar(
                radius: 12,
                backgroundColor: Color(category.colorValue),
              ),
              title: Text(category.name),
              subtitle: Text(
                'Este mes: ${FinanceMoney.format(monthTotal)} · '
                '$count ${count == 1 ? 'movimiento' : 'movimientos'}',
              ),
              onTap: () =>
                  showCategoryEditor(context, type: type, existing: category),
              trailing: IconButton(
                tooltip: 'Borrar',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context, category.id, category.name),
              ),
            );
          },
        );
      },
    );
  }
}

class _WalletsList extends StatelessWidget {
  const _WalletsList();

  Future<void> _delete(BuildContext context, String id, String name) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Borrar billetera',
      message:
          'Se va a borrar "$name". Sus egresos no se borran: '
          'van a mostrar "$deletedWalletLabel".',
      confirmLabel: 'Borrar',
      isDestructive: true,
    );
    if (confirmed && context.mounted) {
      context.read<FinanzasCubit>().deleteWallet(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FinanzasCubit, FinanzasState>(
      builder: (context, state) {
        if (state.wallets.isEmpty) {
          return const AppCenteredMessageState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Todavía no tenés billeteras',
            message: 'Agregá las cuentas o apps con las que transferís.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 88),
          itemCount: state.wallets.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final wallet = state.wallets[index];
            final count = state.movements
                .where((m) => m.walletId == wallet.id)
                .length;
            return ListTile(
              leading: const Icon(Icons.account_balance_wallet_outlined),
              title: Text(wallet.name),
              subtitle: Text('$count ${count == 1 ? 'egreso' : 'egresos'}'),
              onTap: () => showWalletEditor(context, existing: wallet),
              trailing: IconButton(
                tooltip: 'Borrar',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context, wallet.id, wallet.name),
              ),
            );
          },
        );
      },
    );
  }
}
