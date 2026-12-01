import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_movement.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_cubit.dart';

/// Receipt of a movement: the copy on this phone while it is pending upload,
/// or the uploaded image in Firebase Storage. Tapping it opens it full
/// screen.
class FinanceReceiptImage extends StatefulWidget {
  final FinanceMovement movement;
  final double height;

  const FinanceReceiptImage({
    super.key,
    required this.movement,
    this.height = 180,
  });

  @override
  State<FinanceReceiptImage> createState() => _FinanceReceiptImageState();
}

/// Where the image comes from: a local file or a download URL.
typedef _ReceiptSource = ({String? filePath, String? url});

class _FinanceReceiptImageState extends State<FinanceReceiptImage> {
  late Future<_ReceiptSource> _source;

  @override
  void initState() {
    super.initState();
    _source = _resolve();
  }

  @override
  void didUpdateWidget(covariant FinanceReceiptImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.movement;
    final after = widget.movement;
    if (before.id != after.id ||
        before.receiptPath != after.receiptPath ||
        before.receiptPending != after.receiptPending ||
        before.updatedAt != after.updatedAt) {
      _source = _resolve();
    }
  }

  Future<_ReceiptSource> _resolve() async {
    final cubit = context.read<FinanzasCubit>();
    final movement = widget.movement;
    if (movement.receiptPending) {
      return (filePath: await cubit.localReceiptPath(movement.id), url: null);
    }
    final remote = movement.receiptPath;
    if (remote == null) return (filePath: null, url: null);
    return (filePath: null, url: await cubit.receiptUrl(remote));
  }

  Widget _image(_ReceiptSource source, {BoxFit fit = BoxFit.cover}) {
    Widget broken(BuildContext _, Object _, StackTrace? _) =>
        const Center(child: Icon(Icons.broken_image_outlined));
    if (source.filePath != null) {
      return Image.file(
        File(source.filePath!),
        fit: fit,
        width: double.infinity,
        errorBuilder: broken,
      );
    }
    return CachedNetworkImage(
      imageUrl: source.url!,
      fit: fit,
      width: double.infinity,
      errorWidget: (_, _, _) =>
          const Center(child: Icon(Icons.broken_image_outlined)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ReceiptSource>(
      future: _source,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SizedBox(
            height: widget.height,
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        final source = snapshot.data;
        if (source == null || (source.filePath == null && source.url == null)) {
          return SizedBox(
            height: widget.height / 2,
            child: Center(
              child: Text(
                widget.movement.receiptPending
                    ? 'La imagen ya no está en este teléfono.'
                    : 'No se pudo cargar el comprobante.',
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: widget.height,
              child: GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      backgroundColor: Colors.black,
                      appBar: AppBar(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        title: const Text('Comprobante'),
                      ),
                      body: InteractiveViewer(
                        child: Center(
                          child: _image(source, fit: BoxFit.contain),
                        ),
                      ),
                    ),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _image(source),
                ),
              ),
            ),
            if (source.filePath != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Icon(
                      Icons.cloud_off_outlined,
                      size: 16,
                      color: Theme.of(context).hintColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Guardado solo en este teléfono. Se sube desde '
                        'Configuración → "Subir comprobantes".',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
