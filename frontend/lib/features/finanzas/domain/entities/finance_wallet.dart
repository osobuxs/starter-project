import 'package:equatable/equatable.dart';

/// Account, card or app used to pay by transfer or debit (for example,
/// "Mercado Pago").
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
