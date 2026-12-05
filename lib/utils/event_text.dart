import '../models/event.dart';
import '../models/role.dart';

/// Число со знаком: +3, −3 (настоящий минус) или 0.
String signedCount(int value) {
  if (value > 0) return '+$value';
  if (value < 0) return '−${-value}';
  return '0';
}

/// Заголовок события в истории.
String eventTitle(Event event) {
  final delta = event.delta;
  return switch (event.type) {
    EventType.autoChange => delta < 0
        ? 'По весу убыло: ${-delta}'
        : delta > 0
            ? 'По весу прибыло: $delta'
            : 'Измерение без изменений',
    EventType.manualMark =>
      delta < 0 ? 'Отметка: взял ${-delta}' : 'Отметка: положил $delta',
    EventType.adminCorrection =>
      'Коррекция администратора (${signedCount(delta)})',
    EventType.calibration => 'Калибровка',
  };
}

/// Кто выполнил действие: роль или датчик.
String eventSource(Event event) => event.actor?.label ?? 'Датчик';

/// Текст подтверждения ручной отметки; null, если подтверждение не нужно.
String? confirmationText(ConfirmationStatus status) => switch (status) {
      ConfirmationStatus.notApplicable => null,
      ConfirmationStatus.pending => 'Ожидает подтверждения весом',
      ConfirmationStatus.confirmed => 'Подтверждено весом',
      ConfirmationStatus.mismatch => 'Расхождение с весом',
    };
