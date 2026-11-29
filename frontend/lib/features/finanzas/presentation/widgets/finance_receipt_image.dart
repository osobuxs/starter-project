import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_cubit.dart';

/// Receipt stored in Firebase Storage. Tapping it opens it full screen.
class FinanceReceiptImage extends StatefulWidget {
  final String receiptPath;
  final double height;

  const FinanceReceiptImage({
    super.key,
    required this.receiptPath,
    this.height = 180,
  });

  @override
  State<FinanceReceiptImage> createState() => _FinanceReceiptImageState();
}

class _FinanceReceiptImageState extends State<FinanceReceiptImage> {
  late Future<String?> _url;

  @override
  void initState() {
    super.initState();
    _url = context.read<FinanzasCubit>().receiptUrl(widget.receiptPath);
  }

  @override
  void didUpdateWidget(covariant FinanceReceiptImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.receiptPath != widget.receiptPath) {
      _url = context.read<FinanzasCubit>().receiptUrl(widget.receiptPath);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: FutureBuilder<String?>(
        future: _url,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final url = snapshot.data;
          if (url == null) {
            return const Center(
              child: Text('No se pudo cargar el comprobante.'),
            );
          }
          return GestureDetector(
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
                    child: Center(child: CachedNetworkImage(imageUrl: url)),
                  ),
                ),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                width: double.infinity,
                errorWidget: (_, _, _) =>
                    const Center(child: Icon(Icons.broken_image_outlined)),
              ),
            ),
          );
        },
      ),
    );
  }
}
