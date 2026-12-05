import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/cell.dart';
import '../models/measurement.dart';
import '../utils/calculations.dart';

/// График количества деталей по истории измерений. Пунктир показывает
/// минимальный запас.
class CountChart extends StatelessWidget {
  const CountChart({
    super.key,
    required this.cell,
    required this.measurements,
  });

  final Cell cell;
  final List<Measurement> measurements;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (measurements.length < 2) {
      return SizedBox(
        height: 120,
        child: Center(
          child: Text(
            'Для графика пока мало измерений',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      );
    }
    final spots = <FlSpot>[
      for (var i = 0; i < measurements.length; i++)
        FlSpot(
          i.toDouble(),
          calculateCount(
            weight: measurements[i].weightG,
            tare: cell.tareG,
            unitMass: cell.unitMassG,
          ).toDouble(),
        ),
    ];
    final minLine = cell.minStock.toDouble();
    var maxY = minLine > 1 ? minLine : 1.0;
    for (final spot in spots) {
      if (spot.y > maxY) maxY = spot.y;
    }
    return Semantics(
      label: 'График количества деталей за последние '
          '${measurements.length} измерений',
      child: ExcludeSemantics(
        child: SizedBox(
          height: 160,
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: maxY * 1.1,
              titlesData: FlTitlesData(show: false),
              gridData: FlGridData(show: false),
              borderData: FlBorderData(show: false),
              lineTouchData: LineTouchData(enabled: false),
              extraLinesData: ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: minLine,
                    color: scheme.error,
                    strokeWidth: 1.5,
                    dashArray: [6, 4],
                  ),
                ],
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: false,
                  color: scheme.primary,
                  barWidth: 2.5,
                  dotData: FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color: scheme.primary.withAlpha(30),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
