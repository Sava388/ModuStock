import 'dart:math';

import '../models/trial_record.dart';

/// Разделитель полей. Точка с запятой и десятичная запятая открываются в
/// русской локали Excel и Google Таблиц без дополнительной настройки.
const String csvSeparator = ';';

/// Заголовок таблицы испытаний.
const List<String> trialCsvHeader = [
  '№',
  'Время',
  'Ячейка',
  'Название',
  'Реальное, шт.',
  'Расчётное, шт.',
  'Ошибка, шт.',
  'Ошибка, %',
  'Вес, г',
  'Тара, г',
  'Масса детали, г',
  'Погрешность ±, шт.',
  'В пределах погрешности',
];

String _decimal(double value, int digits) =>
    value.toStringAsFixed(digits).replaceAll('.', ',');

String _two(int value) => value.toString().padLeft(2, '0');

String _time(DateTime value) {
  final t = value.toLocal();
  return '${t.year}-${_two(t.month)}-${_two(t.day)} '
      '${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}';
}

String _field(String text) {
  final needsQuotes = text.contains(csvSeparator) ||
      text.contains('"') ||
      text.contains('\n') ||
      text.contains('\r');
  if (!needsQuotes) return text;
  return '"${text.replaceAll('"', '""')}"';
}

/// CSV для таблицы и графика. Записи идут в том порядке, в каком переданы.
String trialsToCsv(List<TrialRecord> records) {
  final buffer = StringBuffer()
    ..write(trialCsvHeader.map(_field).join(csvSeparator))
    ..write('\r\n');
  for (var i = 0; i < records.length; i++) {
    final r = records[i];
    final percent = r.errorPercent;
    final fields = <String>[
      '${i + 1}',
      _time(r.timestamp),
      r.cellId,
      r.cellName,
      '${r.realCount}',
      '${r.calculatedCount}',
      '${r.error}',
      percent == null ? '' : _decimal(percent, 1),
      _decimal(r.weightG, 2),
      _decimal(r.tareG, 2),
      _decimal(r.unitMassG, 3),
      '${r.uncertainty}',
      r.withinUncertainty ? 'да' : 'нет',
    ];
    buffer
      ..write(fields.map(_field).join(csvSeparator))
      ..write('\r\n');
  }
  return buffer.toString();
}

/// Сводка по испытаниям.
class TrialStats {
  const TrialStats({
    required this.count,
    required this.meanAbsError,
    required this.maxAbsError,
    required this.exactCount,
    required this.meanAbsPercent,
  });

  final int count;

  /// Средняя абсолютная ошибка, шт.
  final double meanAbsError;
  final int maxAbsError;

  /// Сколько раз расчёт совпал с реальным количеством.
  final int exactCount;

  /// Средняя абсолютная ошибка в процентах (только записи с реальным > 0).
  final double? meanAbsPercent;
}

TrialStats trialStats(List<TrialRecord> records) {
  if (records.isEmpty) {
    return const TrialStats(
      count: 0,
      meanAbsError: 0,
      maxAbsError: 0,
      exactCount: 0,
      meanAbsPercent: null,
    );
  }
  var sum = 0;
  var maxAbs = 0;
  var exact = 0;
  var percentSum = 0.0;
  var percentCount = 0;
  for (final r in records) {
    sum += r.absError;
    maxAbs = max(maxAbs, r.absError);
    if (r.error == 0) exact += 1;
    final percent = r.errorPercent;
    if (percent != null) {
      percentSum += percent.abs();
      percentCount += 1;
    }
  }
  return TrialStats(
    count: records.length,
    meanAbsError: sum / records.length,
    maxAbsError: maxAbs,
    exactCount: exact,
    meanAbsPercent: percentCount == 0 ? null : percentSum / percentCount,
  );
}
