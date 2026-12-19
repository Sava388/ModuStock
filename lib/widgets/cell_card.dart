import 'package:flutter/material.dart';

import '../models/cell_snapshot.dart';
import '../models/stock_status.dart';
import '../theme/app_tokens.dart';
import '../theme/status_style.dart';
import '../utils/format.dart';
import 'count_with_error.dart';
import 'status_chip.dart';
import 'surface_card.dart';

/// Карточка ячейки в списке остатков.
class CellCard extends StatelessWidget {
  const CellCard({
    super.key,
    required this.snapshot,
    required this.now,
    required this.onTap,
    this.ordered = false,
  });

  final CellSnapshot snapshot;
  final DateTime now;
  final VoidCallback onTap;

  /// Показывать отметку «Заказано».
  final bool ordered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final variant = theme.colorScheme.onSurfaceVariant;
    final cell = snapshot.cell;
    final style = statusStyleOf(snapshot.status, theme.brightness);
    final measurement = snapshot.measurement;
    final updated = measurement == null
        ? 'данных нет'
        : 'обновлено ${formatAgo(measurement.timestamp, now)}';
    final place = cell.location.isEmpty
        ? cell.material
        : '${cell.material} · ${cell.location}';
    final connected = snapshot.status != StockStatus.offline;
    final orderedText = ordered ? ', заказано' : '';
    return Semantics(
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      label: '${cell.name}: ${snapshot.countLabel} ${cell.unit}, '
          'статус ${style.label}, $updated$orderedText',
      child: SurfaceCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cell.name,
                        style: theme.textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        place,
                        style:
                            theme.textTheme.bodySmall?.copyWith(color: variant),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                StatusChip(status: snapshot.status),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                CountWithError(
                  snapshot: snapshot,
                  style: theme.textTheme.headlineMedium,
                  errorStyle: theme.textTheme.titleMedium,
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    '${cell.unit} · мин. ${cell.minStock}',
                    style: theme.textTheme.bodyMedium?.copyWith(color: variant),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (snapshot.uncertainty > 0)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  'Диапазон: ${snapshot.countRangeLabel} ${cell.unit}',
                  style: theme.textTheme.bodySmall?.copyWith(color: variant),
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: snapshot.progress,
                minHeight: 8,
                color: style.foreground,
                backgroundColor: style.background,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(
                  connected ? Icons.sensors : Icons.sensors_off,
                  size: 18,
                  color: variant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    updated,
                    style: theme.textTheme.bodySmall?.copyWith(color: variant),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (ordered) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Icon(Icons.shopping_cart_checkout, size: 18, color: variant),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    'Заказано',
                    style: theme.textTheme.bodySmall?.copyWith(color: variant),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
