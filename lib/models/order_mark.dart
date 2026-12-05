import '../utils/json_enum.dart';
import 'role.dart';

/// Отметка «заказано» для позиции закупки.
class OrderMark {
  const OrderMark({
    required this.cellId,
    required this.orderedAt,
    required this.orderedBy,
  });

  final String cellId;
  final DateTime orderedAt;
  final Role orderedBy;

  OrderMark copyWith({
    String? cellId,
    DateTime? orderedAt,
    Role? orderedBy,
  }) {
    return OrderMark(
      cellId: cellId ?? this.cellId,
      orderedAt: orderedAt ?? this.orderedAt,
      orderedBy: orderedBy ?? this.orderedBy,
    );
  }

  /// Неизвестная роль читается как employee (наименьшие права).
  factory OrderMark.fromJson(Map<String, dynamic> json) {
    return OrderMark(
      cellId: json['cell_id'] as String,
      orderedAt: DateTime.parse(json['ordered_at'] as String),
      orderedBy: enumFromJson(
        Role.values,
        json['ordered_by'],
        fallback: Role.employee,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cell_id': cellId,
      'ordered_at': orderedAt.toUtc().toIso8601String(),
      'ordered_by': orderedBy.json,
    };
  }
}
