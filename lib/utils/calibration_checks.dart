import 'dart:math';

/// Минимальное число деталей в образце, при котором масса детали считается
/// надёжнее. Рабочее значение, уточнить по испытаниям.
const int minReliableSampleCount = 5;

/// Допустимое относительное расхождение массы детали нового образца и уже
/// сохранённой, при котором образец не считается «не той деталью».
/// Рабочее значение, уточнить по испытаниям.
const double wrongPartTolerance = 0.25;

/// Минимальный запас в граммах ниже тары, после которого лоток считается
/// снятым. Берётся не меньше погрешности веса. Рабочее значение, уточнить
/// по испытаниям.
const double trayRemovedMinMarginG = 2.0;

/// Мало ли деталей в образце для надёжной массы одной детали.
bool isLowSampleCount(
  int sampleCount, {
  int minCount = minReliableSampleCount,
}) {
  return sampleCount > 0 && sampleCount < minCount;
}

/// Накопительное уточнение массы детали: среднее, взвешенное числом деталей.
///
/// [currentWeight] — сколько деталей уже учтено в [currentMassG]. Если ранее
/// масса не накапливалась, результатом будет масса нового образца.
/// Возвращает null, если новый образец непригоден.
double? refineUnitMass({
  required double currentMassG,
  required int currentWeight,
  required double sampleMassG,
  required int sampleCount,
}) {
  if (sampleCount <= 0) return null;
  if (!sampleMassG.isFinite || sampleMassG <= 0) return null;
  if (!currentMassG.isFinite || currentMassG <= 0 || currentWeight <= 0) {
    return sampleMassG;
  }
  final total = currentWeight + sampleCount;
  final mass = (currentMassG * currentWeight + sampleMassG * sampleCount) /
      total;
  return mass.isFinite && mass > 0 ? mass : null;
}

/// Похожа ли масса детали нового образца на сохранённую.
///
/// Если сохранённой массы нет, проверять не с чем и результат true.
bool isSampleMassPlausible({
  required double currentMassG,
  required double sampleMassG,
  double tolerance = wrongPartTolerance,
}) {
  if (!currentMassG.isFinite || currentMassG <= 0) return true;
  if (!sampleMassG.isFinite || sampleMassG <= 0) return false;
  return (sampleMassG - currentMassG).abs() / currentMassG <= tolerance;
}

/// Снят ли лоток: вес заметно ниже тары. Если тара неизвестна, false.
bool isTrayRemoved({
  required double weightG,
  required double tareG,
  double weightErrorG = 0,
}) {
  if (!weightG.isFinite || !tareG.isFinite || tareG <= 0) return false;
  final margin = max(
    trayRemovedMinMarginG,
    weightErrorG.isFinite ? weightErrorG : 0.0,
  );
  return weightG < tareG - margin;
}

/// Количество у границы минимального запаса с учётом погрешности: по самому
/// осторожному краю диапазона запас уже достигнут, а по расчёту ещё нет.
bool isNearMinStock({
  required int count,
  required int uncertainty,
  required int minStock,
}) {
  if (minStock <= 0 || uncertainty <= 0) return false;
  return count > minStock && count - uncertainty <= minStock;
}
