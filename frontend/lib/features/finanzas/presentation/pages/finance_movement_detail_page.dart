import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:news_app_clean_architecture/core/widgets/app_dialogs.dart';
import 'package:news_app_clean_architecture/core/widgets/app_feedback.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_money.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_summary_calculator.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_cubit.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_state.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/pages/finance_movement_form_page.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/utils/finance_formatters.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/utils/finance_palette.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/widgets/finance_receipt_image.dart';

/// Every field of a movement, with Editar and Borrar.
class FinanceMovementDetailPage extends StatelessWidget {
  final String movementId;

  const FinanceMovementDetailPage({super.key, required this.movementId});

  static Future<void> open(BuildContext context, String movementId) {
    final cubit = context.read<FinanzasCubit>();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: FinanceMovementDetailPage(movementId: movementId),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, bool isExpense) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: isExpense ? 'Borrar egreso' : 'Borrar ingreso',
      message:
          'Se va a borrar el movimiento y su comprobante. '
          'No se puede deshacer.',
      confirmLabel: 'Borrar',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    context.read<FinanzasCubit>().deleteMovement(movementId);
    showAppSnackBar(
      context,
      message: 'Movimiento borrado.',
      variant: AppSnackBarVariant.success,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FinanzasCubit, FinanzasState>(
      builder: (context, state) {
        final movement = state.movementById(movementId);
        if (movement == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Movimiento')),
            body: const Center(child: Text('Este movimiento ya no existe.')),
          );
        }
        final isExpense = movement.isExpense;
        final category = state.categoryById(movement.categoryId);
        final method = movement.paymentMethod ?? FinancePaymentMethod.cash;

        return Scaffold(
          appBar: AppBar(
            title: Text(isExpense ? 'Egreso' : 'Ingreso'),
            actions: [
              IconButton(
                tooltip: 'Editar',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final saved = await FinanceMovementFormPage.open(
                    context,
                    type: movement.type,
                    existing: movement,
                  );
                  if (saved == true && context.mounted) {
                    showAppSnackBar(
                      context,
                      message: 'Cambios guardados.',
                      variant: AppSnackBarVariant.success,
                    );
                  }
                },
              ),
              IconButton(
                tooltip: 'Borrar',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context, isExpense),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '${isExpense ? '-' : '+'}${FinanceMoney.format(movement.netCents)}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: isExpense ? financeExpenseColor : financeIncomeColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                movement.description,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: CircleAvatar(
                        radius: 10,
                        backgroundColor: Color(
                          category?.colorValue ?? uncategorizedColorValue,
                        ),
                      ),
                      title: const Text('Categoría'),
                      subtitle: Text(category?.name ?? uncategorizedLabel),
                    ),
                    ListTile(
                      leading: const Icon(Icons.event),
                      title: const Text('Fecha y hora'),
                      subtitle: Text(
                        formatFinanceDateTime(movement.occurredAt),
                      ),
                    ),
                    if (isExpense) ...[
                      ListTile(
                        leading: Icon(financePaymentIcon(method)),
                        title: const Text('Medio de pago'),
                        subtitle: Text(
                          method.usesWallet
                              ? '${method.label} · '
                                    '${state.walletById(movement.walletId)?.name ?? deletedWalletLabel}'
                              : method.label,
                        ),
                      ),
                      if (movement.recipient != null)
                        ListTile(
                          leading: const Icon(Icons.person_outline),
                          title: const Text('Destinatario'),
                          subtitle: Text(movement.recipient!),
                        ),
                      if (movement.hasReimbursements) ...[
                        ListTile(
                          leading: const Icon(Icons.payments_outlined),
                          title: const Text('Pagaste'),
                          subtitle: Text(
                            FinanceMoney.format(movement.amountCents),
                          ),
                        ),
                        ListTile(
                          leading: const Icon(Icons.group_outlined),
                          title: Text(
                            'Te devolvieron '
                            '${FinanceMoney.format(movement.reimbursedCents)}',
                          ),
                          subtitle: Text(
                            movement.reimbursements
                                .map(
                                  (r) =>
                                      '${r.person}: '
                                      '${FinanceMoney.format(r.amountCents)}',
                                )
                                .join('\n'),
                          ),
                        ),
                      ],
                    ],
                    ListTile(
                      leading: const Icon(Icons.history),
                      title: const Text('Cargado el'),
                      subtitle: Text(
                        formatFinanceDateTime(movement.createdAt) +
                            (movement.updatedAt.isAfter(movement.createdAt)
                                ? ' · editado el '
                                      '${formatFinanceDateTime(movement.updatedAt)}'
                                : ''),
                      ),
                    ),
                  ],
                ),
              ),
              if (isExpense) ...[
                const SizedBox(height: 16),
                Text(
                  'Comprobante',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                if (state.uploadingReceiptIds.contains(movement.id))
                  const Row(
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 8),
                      Text('Subiendo…'),
                    ],
                  )
                else if (movement.hasReceipt)
                  FinanceReceiptImage(movement: movement, height: 260)
                else
                  const Text('Sin comprobante.'),
              ],
            ],
          ),
        );
      },
    );
  }
}
