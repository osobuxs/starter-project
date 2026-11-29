import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_category.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_wallet.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_validators.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_cubit.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/utils/finance_palette.dart';

/// Creates or edits a category. Returns the saved category, or null when
/// cancelled.
Future<FinanceCategory?> showCategoryEditor(
  BuildContext context, {
  required FinanceMovementType type,
  FinanceCategory? existing,
}) {
  final cubit = context.read<FinanzasCubit>();
  return showDialog<FinanceCategory>(
    context: context,
    builder: (_) =>
        _CategoryEditorDialog(cubit: cubit, type: type, existing: existing),
  );
}

/// Creates or edits a wallet. Returns the saved wallet, or null when
/// cancelled.
Future<FinanceWallet?> showWalletEditor(
  BuildContext context, {
  FinanceWallet? existing,
}) {
  final cubit = context.read<FinanzasCubit>();
  return showDialog<FinanceWallet>(
    context: context,
    builder: (_) => _WalletEditorDialog(cubit: cubit, existing: existing),
  );
}

class _CategoryEditorDialog extends StatefulWidget {
  final FinanzasCubit cubit;
  final FinanceMovementType type;
  final FinanceCategory? existing;

  const _CategoryEditorDialog({
    required this.cubit,
    required this.type,
    required this.existing,
  });

  @override
  State<_CategoryEditorDialog> createState() => _CategoryEditorDialogState();
}

class _CategoryEditorDialogState extends State<_CategoryEditorDialog> {
  late final TextEditingController _name;
  late int _colorValue;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _colorValue =
        widget.existing?.colorValue ??
        nextFinanceColor(
          widget.cubit.state.categoriesOf(widget.type).map((c) => c.colorValue),
        ).toARGB32();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final result = widget.cubit.saveCategory(
      id: widget.existing?.id,
      name: _name.text,
      type: widget.type,
      colorValue: _colorValue,
    );
    if (result.error != null) {
      setState(() => _error = result.error);
      return;
    }
    Navigator.of(context).pop(result.item);
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = widget.type == FinanceMovementType.income;
    return AlertDialog(
      title: Text(
        widget.existing == null
            ? (isIncome
                  ? 'Nueva categoría de ingreso'
                  : 'Nueva categoría de egreso')
            : 'Editar categoría',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('finance_category_name'),
              controller: _name,
              autofocus: true,
              maxLength: FinanceLimits.categoryNameMax,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Nombre',
                errorText: _error,
              ),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 8),
            const Text('Color'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final color in financePalette)
                  Semantics(
                    button: true,
                    selected: color.toARGB32() == _colorValue,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () =>
                          setState(() => _colorValue = color.toARGB32()),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: color,
                        child: color.toARGB32() == _colorValue
                            ? const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 18,
                              )
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(onPressed: _save, child: const Text('Guardar')),
      ],
    );
  }
}

class _WalletEditorDialog extends StatefulWidget {
  final FinanzasCubit cubit;
  final FinanceWallet? existing;

  const _WalletEditorDialog({required this.cubit, required this.existing});

  @override
  State<_WalletEditorDialog> createState() => _WalletEditorDialogState();
}

class _WalletEditorDialogState extends State<_WalletEditorDialog> {
  late final TextEditingController _name;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final result = widget.cubit.saveWallet(
      id: widget.existing?.id,
      name: _name.text,
    );
    if (result.error != null) {
      setState(() => _error = result.error);
      return;
    }
    Navigator.of(context).pop(result.item);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null ? 'Nueva billetera' : 'Editar billetera',
      ),
      content: TextField(
        key: const Key('finance_wallet_name'),
        controller: _name,
        autofocus: true,
        maxLength: FinanceLimits.walletNameMax,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: 'Nombre',
          hintText: 'Ej.: Mercado Pago',
          errorText: _error,
        ),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(onPressed: _save, child: const Text('Guardar')),
      ],
    );
  }
}
