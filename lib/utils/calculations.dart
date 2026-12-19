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

/// Число деталей в образце для калибровки по умолчанию.
const int defaultCalibrationSampleCount = 10;

/// Поправка при округлении вверх: убирает ошибки представления дробных чисел
/// (иначе (0,1 + 0,2) / 0,1 дало бы 4 вместо 3).
const double _ceilEpsilon = 1e-9;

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

/// Масса одной детали по образцу: (вес образца − тара) / N, г.
///
/// Возвращает null, если данные непригодны: N не положительное, вес или тара
/// отрицательные или не числа, вес образца не больше тары.
double? unitMassFromSample({
  required double sampleWeight,
  required double tare,
  required int sampleCount,
}) {
  if (sampleCount <= 0) return null;
  if (!sampleWeight.isFinite || !tare.isFinite) return null;
  if (sampleWeight < 0 || tare < 0) return null;
  if (sampleWeight <= tare) return null;
  final mass = (sampleWeight - tare) / sampleCount;
  return mass.isFinite && mass > 0 ? mass : null;
}

/// Погрешность количества, шт.: ceil(погрешность веса / масса детали).
///
/// Если погрешность веса или масса детали не заданы (не положительны), то 0.
/// При положительной погрешности результат не меньше 1.
int countUncertainty({
  required double weightErrorG,
  required double unitMassG,
}) {
  if (!weightErrorG.isFinite || !unitMassG.isFinite) return 0;
  if (weightErrorG <= 0 || unitMassG <= 0) return 0;
  final ratio = weightErrorG / unitMassG;
  if (!ratio.isFinite) return 0;
  return max(1, (ratio - _ceilEpsilon).ceil());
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
