import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:news_app_clean_architecture/core/widgets/app_feedback.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_movement.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_money.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/services/finance_validators.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_cubit.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_state.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/utils/finance_formatters.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/widgets/finance_editor_dialogs.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/widgets/finance_receipt_image.dart';

const _newItemValue = '__new__';

/// Picks a receipt image. Replaceable in tests.
typedef FinanceImagePicker = Future<String?> Function(ImageSource source);

Future<String?> _defaultPickImage(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 80,
  );
  return file?.path;
}

/// Creates or edits an income or an expense.
class FinanceMovementFormPage extends StatefulWidget {
  final FinanceMovementType type;
  final FinanceMovement? existing;
  final DateTime Function() now;
  final FinanceImagePicker pickImage;

  const FinanceMovementFormPage({
    super.key,
    required this.type,
    this.existing,
    this.now = DateTime.now,
    this.pickImage = _defaultPickImage,
  });

  /// Opens the form sharing the module's cubit.
  static Future<bool?> open(
    BuildContext context, {
    required FinanceMovementType type,
    FinanceMovement? existing,
  }) {
    final cubit = context.read<FinanzasCubit>();
    return Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: FinanceMovementFormPage(type: type, existing: existing),
        ),
      ),
    );
  }

  @override
  State<FinanceMovementFormPage> createState() =>
      _FinanceMovementFormPageState();
}

class _FinanceMovementFormPageState extends State<FinanceMovementFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _description;
  late final TextEditingController _recipient;
  final _amountFocus = FocusNode();

  String? _categoryId;
  late bool _useNow;
  DateTime? _pickedDate;
  TimeOfDay? _pickedTime;
  FinancePaymentMethod? _paymentMethod;
  String? _walletId;
  String? _newReceiptPath;
  bool _removeReceipt = false;
  bool _submitted = false;
  bool _saving = false;

  bool get _isExpense => widget.type == FinanceMovementType.expense;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _amount = TextEditingController(
      text: existing == null ? '' : FinanceMoney.toInput(existing.amountCents),
    );
    _description = TextEditingController(text: existing?.description ?? '');
    _recipient = TextEditingController(text: existing?.recipient ?? '');
    _categoryId = existing?.categoryId;
    _useNow = existing == null;
    if (existing != null) {
      _pickedDate = existing.occurredAt;
      _pickedTime = TimeOfDay.fromDateTime(existing.occurredAt);
    }
    _paymentMethod = existing?.paymentMethod;
    _walletId = existing?.walletId;
    _amountFocus.addListener(() {
      if (!_amountFocus.hasFocus) {
        _amount.text = FinanceMoney.completeInput(_amount.text);
      }
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    _recipient.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  DateTime? get _occurredAt {
    if (_useNow) return null;
    final date = _pickedDate;
    final time = _pickedTime;
    if (date == null || time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  String? get _dateError {
    if (_useNow || !_submitted) return null;
    if (_pickedDate == null || _pickedTime == null) {
      return 'Elegí la fecha y la hora.';
    }
    return FinanceValidators.occurredAt(_occurredAt, widget.now());
  }

  Future<void> _pickDate() async {
    final now = widget.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _pickedDate ?? now,
      firstDate: DateTime(2000),
      lastDate: now,
      helpText: 'Fecha del movimiento',
    );
    if (picked != null) setState(() => _pickedDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _pickedTime ?? TimeOfDay.fromDateTime(widget.now()),
      helpText: 'Hora del movimiento',
    );
    if (picked != null) setState(() => _pickedTime = picked);
  }

  Future<void> _onCategoryChanged(String? value) async {
    if (value != _newItemValue) {
      setState(() => _categoryId = value);
      return;
    }
    final created = await showCategoryEditor(context, type: widget.type);
    if (!mounted) return;
    setState(() => _categoryId = created?.id ?? _categoryId);
  }

  Future<void> _onWalletChanged(String? value) async {
    if (value != _newItemValue) {
      setState(() => _walletId = value);
      return;
    }
    final created = await showWalletEditor(context);
    if (!mounted) return;
    setState(() => _walletId = created?.id ?? _walletId);
  }

  Future<void> _pickReceipt(ImageSource source) async {
    try {
      final path = await widget.pickImage(source);
      if (path == null || !mounted) return;
      final size = await File(path).length();
      if (!mounted) return;
      if (size > FinanceLimits.receiptMaxBytes) {
        showAppSnackBar(
          context,
          message: 'La imagen supera los 5 MB.',
          variant: AppSnackBarVariant.error,
        );
        return;
      }
      setState(() {
        _newReceiptPath = path;
        _removeReceipt = false;
      });
    } on Exception {
      if (!mounted) return;
      showAppSnackBar(
        context,
        message: 'No se pudo abrir la imagen.',
        variant: AppSnackBarVariant.error,
      );
    }
  }

  void _removeCurrentReceipt() {
    setState(() {
      if (_newReceiptPath != null) {
        _newReceiptPath = null;
      } else {
        _removeReceipt = true;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    _amount.text = FinanceMoney.completeInput(_amount.text);
    setState(() => _submitted = true);
    final fieldsValid = _formKey.currentState!.validate();
    if (!fieldsValid || _dateError != null) return;

    setState(() => _saving = true);
    final error = await context.read<FinanzasCubit>().saveMovement(
      FinanceMovementDraft(
        type: widget.type,
        amountCents: FinanceMoney.parseInput(_amount.text),
        categoryId: _categoryId,
        description: _description.text,
        occurredAt: _occurredAt,
        paymentMethod: _isExpense ? _paymentMethod : null,
        walletId: _isExpense ? _walletId : null,
        recipient: _isExpense ? _recipient.text : null,
      ),
      id: widget.existing?.id,
      newReceiptPath: _isExpense ? _newReceiptPath : null,
      removeReceipt: _isExpense && _removeReceipt,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      showAppSnackBar(
        context,
        message: error,
        variant: AppSnackBarVariant.error,
      );
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final noun = _isExpense ? 'egreso' : 'ingreso';
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Editar $noun' : 'Nuevo $noun')),
      body: BlocBuilder<FinanzasCubit, FinanzasState>(
        builder: (context, state) {
          return Form(
            key: _formKey,
            autovalidateMode: _submitted
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            // A Column keeps every field alive, so Form.validate() checks
            // them all even when they are scrolled out of view.
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _amountField(),
                  const SizedBox(height: 12),
                  _categoryField(state),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('finance_description'),
                    controller: _description,
                    maxLength: FinanceLimits.descriptionMax,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Descripción',
                      border: OutlineInputBorder(),
                    ),
                    validator: FinanceValidators.description,
                  ),
                  _dateFields(),
                  if (_isExpense) ...[
                    const SizedBox(height: 16),
                    _paymentFields(state),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('finance_recipient'),
                      controller: _recipient,
                      maxLength: FinanceLimits.recipientMax,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Destinatario (opcional)',
                        border: OutlineInputBorder(),
                      ),
                      validator: FinanceValidators.recipient,
                    ),
                    const SizedBox(height: 8),
                    _receiptField(),
                  ],
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    key: const Key('finance_save'),
                    onPressed: _save,
                    icon: const Icon(Icons.check),
                    label: const Text('Guardar'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _amountField() {
    return TextFormField(
      key: const Key('finance_amount'),
      controller: _amount,
      focusNode: _amountFocus,
      autofocus: widget.existing == null,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: const [FinanceAmountInputFormatter()],
      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      decoration: const InputDecoration(
        labelText: 'Monto',
        prefixText: r'$ ',
        hintText: '0,00',
        border: OutlineInputBorder(),
      ),
      validator: FinanceValidators.amountInput,
    );
  }

  Widget _categoryField(FinanzasState state) {
    final categories = state.categoriesOf(widget.type);
    final known = categories.any((c) => c.id == _categoryId);
    return DropdownButtonFormField<String>(
      key: const Key('finance_category'),
      initialValue: known ? _categoryId : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Categoría',
        border: const OutlineInputBorder(),
        helperText: _categoryId != null && !known
            ? 'La categoría original fue eliminada. Elegí otra.'
            : null,
      ),
      items: [
        for (final category in categories)
          DropdownMenuItem(
            value: category.id,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 7,
                  backgroundColor: Color(category.colorValue),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(category.name, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
        const DropdownMenuItem(
          value: _newItemValue,
          child: Row(
            children: [
              Icon(Icons.add, size: 18),
              SizedBox(width: 8),
              Text('Nueva categoría'),
            ],
          ),
        ),
      ],
      onChanged: _onCategoryChanged,
      validator: (value) => FinanceValidators.categoryId(
        value == _newItemValue ? null : (known ? _categoryId : null),
      ),
    );
  }

  Widget _dateFields() {
    final error = _dateError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          key: const Key('finance_use_now'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('Usar fecha y hora actual'),
          value: _useNow,
          onChanged: (value) => setState(() {
            _useNow = value ?? true;
            if (!_useNow) {
              final now = widget.now();
              _pickedDate ??= now;
              _pickedTime ??= TimeOfDay.fromDateTime(now);
            }
          }),
        ),
        if (!_useNow)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('finance_pick_date'),
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                    _pickedDate == null
                        ? 'Fecha'
                        : formatFinanceDate(_pickedDate!),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('finance_pick_time'),
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule),
                  label: Text(
                    _pickedTime == null ? 'Hora' : _pickedTime!.format(context),
                  ),
                ),
              ),
            ],
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }

  Widget _paymentFields(FinanzasState state) {
    final methodError = _submitted
        ? FinanceValidators.paymentMethod(_paymentMethod)
        : null;
    final knownWallet = state.wallets.any((w) => w.id == _walletId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Medio de pago'),
        const SizedBox(height: 8),
        SegmentedButton<FinancePaymentMethod>(
          key: const Key('finance_payment_method'),
          emptySelectionAllowed: true,
          segments: const [
            ButtonSegment(
              value: FinancePaymentMethod.cash,
              icon: Icon(Icons.payments_outlined),
              label: Text('Efectivo'),
            ),
            ButtonSegment(
              value: FinancePaymentMethod.transfer,
              icon: Icon(Icons.account_balance),
              label: Text('Transferencia'),
            ),
          ],
          selected: {?_paymentMethod},
          onSelectionChanged: (selection) => setState(
            () => _paymentMethod = selection.isEmpty ? null : selection.first,
          ),
        ),
        if (methodError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              methodError,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (_paymentMethod == FinancePaymentMethod.transfer) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: const Key('finance_wallet'),
            initialValue: knownWallet ? _walletId : null,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Billetera',
              border: const OutlineInputBorder(),
              helperText: _walletId != null && !knownWallet
                  ? 'La billetera original fue eliminada. Elegí otra.'
                  : null,
            ),
            items: [
              for (final wallet in state.wallets)
                DropdownMenuItem(value: wallet.id, child: Text(wallet.name)),
              const DropdownMenuItem(
                value: _newItemValue,
                child: Row(
                  children: [
                    Icon(Icons.add, size: 18),
                    SizedBox(width: 8),
                    Text('Nueva billetera'),
                  ],
                ),
              ),
            ],
            onChanged: _onWalletChanged,
            validator: (_) => FinanceValidators.wallet(
              _paymentMethod,
              knownWallet ? _walletId : null,
            ),
          ),
        ],
      ],
    );
  }

  Widget _receiptField() {
    final existing = widget.existing;
    final showExisting =
        _newReceiptPath == null &&
        !_removeReceipt &&
        existing != null &&
        existing.hasReceipt;
    final hasImage = _newReceiptPath != null || showExisting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Comprobante (opcional)'),
        const SizedBox(height: 8),
        if (_newReceiptPath != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              File(_newReceiptPath!),
              height: 180,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox(
                height: 60,
                child: Center(child: Icon(Icons.image_outlined)),
              ),
            ),
          )
        else if (showExisting)
          FinanceReceiptImage(movement: existing!),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => _pickReceipt(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Cámara'),
            ),
            OutlinedButton.icon(
              onPressed: () => _pickReceipt(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Galería'),
            ),
            if (hasImage)
              TextButton.icon(
                onPressed: _removeCurrentReceipt,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Quitar'),
              ),
          ],
        ),
      ],
    );
  }
}
