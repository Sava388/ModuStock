import '../utils/calculations.dart';
import '../utils/count_text.dart';
import 'cell.dart';
import 'measurement.dart';
import 'stock_status.dart';

/// Ячейка вместе с последним измерением и вычисленными величинами.
class CellSnapshot {
  const CellSnapshot({
    required this.cell,
    required this.count,
    required this.status,
    this.measurement,
  });

  /// Количество и статус считаются только чистыми функциями из calculations.dart.
  factory CellSnapshot.from(
    Cell cell,
    Measurement? measurement,
    DateTime now,
  ) {
    final count = measurement == null
        ? 0
        : calculateCount(
            weight: measurement.weightG,
            tare: cell.tareG,
            unitMass: cell.unitMassG,
          );
    return CellSnapshot(
      cell: cell,
      measurement: measurement,
      count: count,
      status: calculateStatus(
        count: count,
        minStock: cell.minStock,
        lastMeasurementAt: measurement?.timestamp,
        now: now,
      ),
    );
  }

  final Cell cell;
  final Measurement? measurement;
  final int count;
  final StockStatus status;

  /// Заполнение относительно 3 × минимального запаса, 0..1.
  double get progress =>
      calculateProgress(count: count, minStock: cell.minStock);

  /// Погрешность количества, шт. Без измерения или без заданной
  /// погрешности веса равна 0.
  int get uncertainty => measurement == null
      ? 0
      : countUncertainty(
          weightErrorG: cell.weightErrorG,
          unitMassG: cell.unitMassG,
        );

  /// Количество для экрана: «≈ 118 (±2)» или «118».
  String get countLabel => formatCountWithUncertainty(count, uncertainty);

  /// Диапазон количества: «116–120» или «118».
  String get countRangeLabel => formatCountRange(count, uncertainty);

  /// Показывать ли предупреждение о точности для очень лёгких деталей.
  bool get hasAccuracyWarning => isVeryLightPart(cell.unitMassG);
}
