import 'package:flutter/material.dart';

import '../models/event.dart';
import '../theme/app_tokens.dart';
import '../utils/event_text.dart';
import '../utils/format.dart';

/// Событие в истории: заголовок, время, кто сделал, комментарий и статус
/// подтверждения (значком и текстом).
class EventTile extends StatelessWidget {
  const EventTile({super.key, required this.event, this.cellName});

  final Event event;

  /// Название ячейки; показывается в общей истории.
  final String? cellName;

  IconData _icon() => switch (event.type) {
        EventType.autoChange => Icons.scale_outlined,
        EventType.manualMark => Icons.edit_note,
        EventType.adminCorrection => Icons.admin_panel_settings_outlined,
        EventType.calibration => Icons.tune,
      };

  IconData _confirmIcon() => switch (event.confirmation) {
        ConfirmationStatus.pending => Icons.hourglass_empty,
        ConfirmationStatus.confirmed => Icons.check_circle_outline,
        ConfirmationStatus.mismatch => Icons.error_outline,
        ConfirmationStatus.notApplicable => Icons.remove,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final variant = theme.colorScheme.onSurfaceVariant;
    final confirmation = confirmationText(event.confirmation);
    final name = cellName;
    final comment = event.comment;
    final confirmColor = event.confirmation == ConfirmationStatus.mismatch
        ? theme.colorScheme.error
        : variant;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_icon(), color: variant),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(eventTitle(event), style: theme.textTheme.titleSmall),
                  if (name != null)
                    Text(
                      name,
                      style:
                          theme.textTheme.bodySmall?.copyWith(color: variant),
                    ),
                  Text(
                    '${formatDateTime(event.timestamp)} · ${eventSource(event)}',
                    style: theme.textTheme.bodySmall?.copyWith(color: variant),
                  ),
                  if (comment != null && comment.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Text(comment, style: theme.textTheme.bodyMedium),
                    ),
                  if (confirmation != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Row(
                        children: [
                          Icon(_confirmIcon(), size: 18, color: confirmColor),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              confirmation,
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: confirmColor),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              children: [
                Text('${event.countAfter}', style: theme.textTheme.titleMedium),
                Text(
                  'остаток',
                  style: theme.textTheme.bodySmall?.copyWith(color: variant),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
