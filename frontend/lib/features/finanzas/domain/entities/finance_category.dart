import 'package:equatable/equatable.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';

/// User-defined group of movements of one type, with its chart color.
class FinanceCategory extends Equatable {
  final String id;
  final String name;
  final FinanceMovementType type;

  /// ARGB color value.
  final int colorValue;
  final DateTime createdAt;

  const FinanceCategory({
    required this.id,
    required this.name,
    required this.type,
    required this.colorValue,
    required this.createdAt,
  });

  FinanceCategory copyWith({String? name, int? colorValue}) {
    return FinanceCategory(
      id: id,
      name: name ?? this.name,
      type: type,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [id, name, type, colorValue, createdAt];
}
