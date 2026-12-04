/// Одно измерение массы ячейки (приходит от датчика через сервер).
class Measurement {
  const Measurement({
    required this.cellId,
    required this.weightG,
    required this.timestamp,
    this.stable = true,
  });

  final String cellId;

  /// Полная масса лотка с деталями, г.
  final double weightG;
  final DateTime timestamp;

  /// Стабильное ли измерение. Ручные отметки подтверждаются только стабильными.
  final bool stable;

  Measurement copyWith({
    String? cellId,
    double? weightG,
    DateTime? timestamp,
    bool? stable,
  }) {
    return Measurement(
      cellId: cellId ?? this.cellId,
      weightG: weightG ?? this.weightG,
      timestamp: timestamp ?? this.timestamp,
      stable: stable ?? this.stable,
    );
  }

  factory Measurement.fromJson(Map<String, dynamic> json) {
    return Measurement(
      cellId: json['cell_id'] as String,
      weightG: (json['weight_g'] as num).toDouble(),
      timestamp: DateTime.parse(json['timestamp'] as String),
      stable: json['stable'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cell_id': cellId,
      'weight_g': weightG,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'stable': stable,
    };
  }
}
