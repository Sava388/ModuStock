import 'package:flutter/material.dart';

import '../models/stock_status.dart';
import '../theme/app_tokens.dart';
import '../theme/status_style.dart';

/// Статус ячейки: значок и текст на цветной подложке.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final StockStatus status;

  @override
  Widget build(BuildContext context) {
    final style = statusStyleOf(status, Theme.of(context).brightness);
    return Semantics(
      label: 'Статус: ${style.label}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(style.icon, size: 18, color: style.foreground),
            const SizedBox(width: AppSpacing.xs),
            Text(
              style.label,
              style: TextStyle(
                color: style.foreground,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
