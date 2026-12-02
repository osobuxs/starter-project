import 'package:flutter/material.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_category.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_movement.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_money.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_summary_calculator.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/utils/finance_formatters.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/utils/finance_palette.dart';

/// One row of the Ingresos / Egresos lists.
class FinanceMovementTile extends StatelessWidget {
  final FinanceMovement movement;
  final FinanceCategory? category;
  final bool uploadingReceipt;
  final VoidCallback onTap;

  const FinanceMovementTile({
    super.key,
    required this.movement,
    required this.category,
    required this.onTap,
    this.uploadingReceipt = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = Color(category?.colorValue ?? uncategorizedColorValue);
    final isExpense = movement.isExpense;
    final details = [
      category?.name ?? uncategorizedLabel,
      formatFinanceDateTime(movement.occurredAt),
    ].join(' · ');

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.18),
        child: Icon(
          isExpense ? Icons.south_east : Icons.north_east,
          color: color,
        ),
      ),
      title: Text(
        movement.description,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Row(
        children: [
          Flexible(
            child: Text(details, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          if (isExpense) ...[
            const SizedBox(width: 6),
            Icon(
              financePaymentIcon(
                movement.paymentMethod ?? FinancePaymentMethod.cash,
              ),
              size: 16,
              semanticLabel:
                  (movement.paymentMethod ?? FinancePaymentMethod.cash).label,
            ),
          ],
          if (uploadingReceipt) ...[
            const SizedBox(width: 6),
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ] else if (movement.hasReceipt) ...[
            const SizedBox(width: 4),
            const Icon(
              Icons.attach_file,
              size: 16,
              semanticLabel: 'Comprobante',
            ),
          ],
          if (movement.hasReimbursements) ...[
            const SizedBox(width: 4),
            const Icon(
              Icons.group_outlined,
              size: 16,
              semanticLabel: 'Con reintegros',
            ),
          ],
        ],
      ),
      trailing: Text(
        '${isExpense ? '-' : '+'}${FinanceMoney.format(movement.netCents)}',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: isExpense ? financeExpenseColor : financeIncomeColor,
        ),
      ),
    );
  }
}
