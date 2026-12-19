import 'package:flutter/material.dart';

import '../models/cell_snapshot.dart';
import 'animated_count.dart';

/// Количество ячейки: «≈ 118 (±2)» или «118». Число анимируется.
class CountWithError extends StatelessWidget {
  const CountWithError({
    super.key,
    required this.snapshot,
    this.style,
    this.errorStyle,
  });

  final CellSnapshot snapshot;
  final TextStyle? style;

  /// Стиль знака «≈» и погрешности; по умолчанию как у числа.
  final TextStyle? errorStyle;

  @override
  Widget build(BuildContext context) {
    final uncertainty = snapshot.uncertainty;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        if (uncertainty > 0) Text('≈ ', style: errorStyle ?? style),
        AnimatedCount(value: snapshot.count, style: style),
        if (uncertainty > 0)
          Text(' (±$uncertainty)', style: errorStyle ?? style),
      ],
    );
  }
}
