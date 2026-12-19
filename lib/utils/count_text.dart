import 'dart:math';

/// Количество с погрешностью: «≈ 118 (±2)». Если погрешность не задана
/// (ноль или меньше), возвращает просто «118».
String formatCountWithUncertainty(int count, int uncertainty) {
  if (uncertainty <= 0) return '$count';
  return '≈ $count (±$uncertainty)';
}

/// Диапазон количества: «116–120». Нижняя граница не меньше нуля.
/// Без погрешности возвращает просто число.
String formatCountRange(int count, int uncertainty) {
  if (uncertainty <= 0) return '$count';
  final low = max(0, count - uncertainty);
  final high = count + uncertainty;
  return '$low–$high';
}
