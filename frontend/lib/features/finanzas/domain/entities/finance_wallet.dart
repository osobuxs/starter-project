import 'package:equatable/equatable.dart';

/// Account or app used to pay a transfer (for example, "Mercado Pago").
class FinanceWallet extends Equatable {
  final String id;
  final String name;
  final DateTime createdAt;

  const FinanceWallet({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  FinanceWallet copyWith({String? name}) {
    return FinanceWallet(id: id, name: name ?? this.name, createdAt: createdAt);
  }

  @override
  List<Object?> get props => [id, name, createdAt];
}
