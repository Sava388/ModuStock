import '../utils/json_enum.dart';
import 'role.dart';

/// Тип события в истории.
enum EventType implements JsonEnum {
  /// Изменение количества по измерению массы.
  autoChange('auto_change'),

  /// Ручная отметка «взял/положил»: не меняет массу и количество.
  manualMark('manual_mark'),

  /// Коррекция администратора с комментарием.
  adminCorrection('admin_correction'),

  /// Калибровка (тара, масса детали).
  calibration('calibration');

  const EventType(this.json);

  @override
  final String json;
}

/// Подтверждение ручной отметки измерением массы.
enum ConfirmationStatus implements JsonEnum {
  /// Событие не требует подтверждения.
  notApplicable('not_applicable'),

  /// Ожидает подтверждения весом.
  pending('pending'),

  /// Следующее стабильное измерение совпало с отметкой.
  confirmed('confirmed'),

  /// Следующее стабильное измерение не совпало с отметкой.
  mismatch('mismatch');

  const ConfirmationStatus(this.json);

  @override
  final String json;
}

/// Событие в истории ячейки.
class Event {
  const Event({
    required this.id,
    required this.cellId,
    required this.type,
    required this.timestamp,
    required this.delta,
    required this.countAfter,
    this.actor,
    this.comment,
    this.confirmation = ConfirmationStatus.notApplicable,
  });

  final String id;
  final String cellId;
  final EventType type;
  final DateTime timestamp;

  /// Изменение количества со знаком (для ручной отметки: заявленное).
  final int delta;

  /// Количество после события.
  final int countAfter;

  /// Кто выполнил действие; null означает систему (датчик).
  final Role? actor;
  final String? comment;
  final ConfirmationStatus confirmation;

  /// Взято ли (для ручных отметок и изменений по массе).
  bool get isTaken => delta < 0;

  /// Копия события. Поля comment и actor нельзя сбросить в null через copyWith.
  Event copyWith({
    String? id,
    String? cellId,
    EventType? type,
    DateTime? timestamp,
    int? delta,
    int? countAfter,
    Role? actor,
    String? comment,
    ConfirmationStatus? confirmation,
  }) {
    return Event(
      id: id ?? this.id,
      cellId: cellId ?? this.cellId,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      delta: delta ?? this.delta,
      countAfter: countAfter ?? this.countAfter,
      actor: actor ?? this.actor,
      comment: comment ?? this.comment,
      confirmation: confirmation ?? this.confirmation,
    );
  }

  /// Неизвестный тип события читается как autoChange, неизвестная роль
  /// как employee (наименьшие права).
  factory Event.fromJson(Map<String, dynamic> json) {
    final rawActor = json['actor_role'];
    return Event(
      id: json['id'] as String,
      cellId: json['cell_id'] as String,
      type: enumFromJson(
        EventType.values,
        json['type'],
        fallback: EventType.autoChange,
      ),
      timestamp: DateTime.parse(json['timestamp'] as String),
      delta: (json['delta'] as num).toInt(),
      countAfter: (json['count_after'] as num).toInt(),
      actor: rawActor == null
          ? null
          : enumFromJson(Role.values, rawActor, fallback: Role.employee),
      comment: json['comment'] as String?,
      confirmation: enumFromJson(
        ConfirmationStatus.values,
        json['confirmation'],
        fallback: ConfirmationStatus.notApplicable,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'cell_id': cellId,
      'type': type.json,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'delta': delta,
      'count_after': countAfter,
      'actor_role': actor?.json,
      'comment': comment,
      'confirmation': confirmation.json,
    };
  }
}
