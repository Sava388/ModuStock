import 'dart:math';

import '../models/event.dart';
import '../models/stock_status.dart';

/// Через сколько без измерений ячейка считается «Нет связи».
const Duration offlineTimeout = Duration(seconds: 30);

/// Прогресс считается относительно этого числа минимальных запасов.
const int progressFullMultiplier = 3;

/// Множитель рекомендуемого пополнения по умолчанию (до 2 × minStock).
const double defaultPurchaseMultiplier = 2.0;

/// Условный порог «очень лёгкой» детали, г. Это рабочая эвристика для
/// предупреждения в интерфейсе, а не результат испытаний точности.
const double lightPartThresholdG = 1.0;

/// Количество деталей: max(0, round((weight - tare) / unitMass)).
///
/// Если масса детали не положительна или результат не число, возвращает 0.
int calculateCount({
  required double weight,
  required double tare,
  required double unitMass,
}) {
  if (unitMass <= 0) return 0;
  final raw = (weight - tare) / unitMass;
  if (!raw.isFinite) return 0;
  return max(0, raw.round());
}

/// Статус ячейки. «Нет связи» проверяется первым: если данных нет или они
/// старше [offlineTimeout], остальные статусы недостоверны.
StockStatus calculateStatus({
  required int count,
  required int minStock,
  required DateTime? lastMeasurementAt,
  required DateTime now,
}) {
  if (lastMeasurementAt == null ||
      now.difference(lastMeasurementAt) > offlineTimeout) {
    return StockStatus.offline;
  }
  if (count <= 0) return StockStatus.empty;
  if (count <= minStock) return StockStatus.low;
  return StockStatus.normal;
}

/// Прогресс в карточке: count / (3 * minStock), ограничен диапазоном 0..1.
///
/// Если минимальный запас не задан (<= 0), прогресс равен 1 при наличии
/// деталей и 0 при их отсутствии.
double calculateProgress({required int count, required int minStock}) {
  if (minStock <= 0) return count > 0 ? 1.0 : 0.0;
  final value = count / (progressFullMultiplier * minStock);
  return value.clamp(0.0, 1.0).toDouble();
}

/// Рекомендуемое количество для пополнения: max(0, k * minStock - count).
int recommendedPurchaseQty({
  required int count,
  required int minStock,
  double multiplier = defaultPurchaseMultiplier,
}) {
  final target = (multiplier * minStock).ceil();
  return max(0, target - count);
}

/// Подтверждена ли ручная отметка следующим стабильным измерением.
///
/// [markDelta] заявленное изменение (со знаком), [countBefore] количество
/// на момент отметки, [countAfter] количество по новому измерению.
ConfirmationStatus resolveManualMark({
  required int markDelta,
  required int countBefore,
  required int countAfter,
}) {
  return countAfter - countBefore == markDelta
      ? ConfirmationStatus.confirmed
      : ConfirmationStatus.mismatch;
}

/// Нужно ли предупреждение о точности для очень лёгких деталей.
bool isVeryLightPart(
  double unitMassG, {
  double thresholdG = lightPartThresholdG,
}) {
  return unitMassG > 0 && unitMassG < thresholdG;
}
