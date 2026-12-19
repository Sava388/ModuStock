/// Одна запись режима испытаний: реальное количество деталей против расчётного.
class TrialRecord {
  const TrialRecord({
    required this.timestamp,
    required this.cellId,
    required this.cellName,
    required this.realCount,
    required this.calculatedCount,
    required this.weightG,
    required this.tareG,
    required this.unitMassG,
    required this.uncertainty,
  });

  final DateTime timestamp;
  final String cellId;
  final String cellName;

  /// Количество, пересчитанное вручную.
  final int realCount;

  /// Количество, которое показало приложение.
  final int calculatedCount;
  final double weightG;
  final double tareG;
  final double unitMassG;

  /// Погрешность количества на момент записи, шт.
  final int uncertainty;

  /// Ошибка подсчёта, шт.: расчётное минус реальное.
  int get error => calculatedCount - realCount;

  int get absError => error.abs();

  /// Ошибка в процентах от реального количества; null, если реальное равно 0.
  double? get errorPercent => realCount > 0 ? error * 100 / realCount : null;

  /// Попало ли реальное количество в диапазон «расчётное ± погрешность».
  bool get withinUncertainty => absError <= uncertainty;
}
