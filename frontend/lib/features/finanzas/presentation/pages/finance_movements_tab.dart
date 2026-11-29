import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:news_app_clean_architecture/core/widgets/app_feedback.dart';
import 'package:news_app_clean_architecture/core/widgets/app_state_views.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_period.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_money.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_summary_calculator.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_cubit.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_state.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/pages/finance_movement_detail_page.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/pages/finance_movement_form_page.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/utils/finance_palette.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/widgets/finance_editor_dialogs.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/widgets/finance_movement_tile.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/widgets/finance_period_selector.dart';

/// Ingresos or Egresos: period filter, total and list, with a `+` button.
class FinanceMovementsTab extends StatefulWidget {
  final FinanceMovementType type;
  final DateTime Function() now;

  const FinanceMovementsTab({
    super.key,
    required this.type,
    this.now = DateTime.now,
  });

  @override
  State<FinanceMovementsTab> createState() => _FinanceMovementsTabState();
}

class _FinanceMovementsTabState extends State<FinanceMovementsTab> {
  late FinancePeriod _period = FinancePeriod.currentMonth(widget.now());

  bool get _isIncome => widget.type == FinanceMovementType.income;

  Future<void> _add() async {
    final saved = await FinanceMovementFormPage.open(
      context,
      type: widget.type,
    );
    if (saved == true && mounted) {
      showAppSnackBar(
        context,
        message: _isIncome ? 'Ingreso guardado.' : 'Egreso guardado.',
        variant: AppSnackBarVariant.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FinanzasCubit, FinanzasState>(
      builder: (context, state) {
        final movements = FinanceSummaryCalculator.filter(
          state.movements,
          period: _period,
          type: widget.type,
        );
        final total = FinanceSummaryCalculator.total(movements);
        final hasCategories = state.categoriesOf(widget.type).isNotEmpty;

        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: FloatingActionButton(
            heroTag: 'finance_add_${widget.type.wireName}',
            tooltip: _isIncome ? 'Agregar ingreso' : 'Agregar egreso',
            onPressed: _add,
            child: const Icon(Icons.add),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: FinancePeriodSelector(
                  period: _period,
                  now: widget.now,
                  onChanged: (period) => setState(() => _period = period),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Text(
                      _isIncome ? 'Total ingresado' : 'Total gastado',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const Spacer(),
                    Text(
                      FinanceMoney.format(total),
                      key: const Key('finance_list_total'),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: _isIncome
                            ? financeIncomeColor
                            : financeExpenseColor,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: movements.isEmpty
                    ? SingleChildScrollView(
                        child: AppCenteredMessageState(
                          icon: _isIncome
                              ? Icons.savings_outlined
                              : Icons.receipt_long_outlined,
                          title: _isIncome
                              ? 'No hay ingresos en este período'
                              : 'No hay egresos en este período',
                          message: hasCategories
                              ? 'Tocá + para cargar uno.'
                              : 'Empezá creando tu primera categoría.',
                          actionLabel: hasCategories ? null : 'Crear categoría',
                          actionIcon: Icons.add,
                          onPressed: hasCategories
                              ? null
                              : () => showCategoryEditor(
                                  context,
                                  type: widget.type,
                                ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 88),
                        itemCount: movements.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, indent: 72),
                        itemBuilder: (context, index) {
                          final movement = movements[index];
                          return FinanceMovementTile(
                            movement: movement,
                            category: state.categoryById(movement.categoryId),
                            uploadingReceipt: state.uploadingReceiptIds
                                .contains(movement.id),
                            onTap: () => FinanceMovementDetailPage.open(
                              context,
                              movement.id,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
