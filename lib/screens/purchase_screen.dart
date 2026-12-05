import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/role.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../state/data_controller.dart';
import '../theme/app_tokens.dart';
import '../utils/error_message.dart';
import '../utils/format.dart';
import '../utils/purchase_list.dart';
import '../widgets/primary_button.dart';
import '../widgets/state_views.dart';
import '../widgets/status_chip.dart';
import '../widgets/surface_card.dart';

/// «Закупка»: позиции со статусом «Мало» и «Пусто», рекомендуемое
/// количество, отметка «Заказано» и отправка списка.
class PurchaseScreen extends StatelessWidget {
  const PurchaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final data = app.data;
    final permissions = app.permissions;
    if (permissions == null || !permissions.canViewPurchase) {
      return const EmptyState(
        icon: Icons.lock_outline,
        title: 'Нет доступа',
        message: 'Закупка доступна закупщику и администратору.',
      );
    }
    switch (data.state) {
      case DataLoadState.loading:
        return const LoadingList();
      case DataLoadState.error:
        return ErrorState(
          message: data.errorMessage ?? 'Не удалось загрузить данные',
          onRetry: () => unawaited(data.retry()),
        );
      case DataLoadState.ready:
        return _buildReady(context, app, canExport: permissions.canExport);
    }
  }

  Widget _buildReady(
    BuildContext context,
    AppController app, {
    required bool canExport,
  }) {
    final data = app.data;
    final theme = Theme.of(context);
    final multiplier = app.settings.settings.purchaseMultiplier;
    final now = app.now();
    final lines = buildPurchaseLines(
      data.snapshots(now),
      data.orderMarks,
      multiplier: multiplier,
    );
    return RefreshIndicator(
      onRefresh: data.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            'Рекомендуемое количество: до ${formatNumber(multiplier)} × минимальный '
            'запас минус текущее. Это ориентир, а не гарантия.',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          if (canExport && lines.isNotEmpty)
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                PrimaryButton(
                  label: 'Поделиться',
                  icon: Icons.share,
                  onPressed: () => unawaited(_share(context, lines, now)),
                ),
                OutlinedButton.icon(
                  onPressed: () => unawaited(_copy(context, lines, now)),
                  icon: const Icon(Icons.copy),
                  label: const Text('Копировать'),
                ),
              ],
            ),
          if (lines.isEmpty)
            const SizedBox(
              height: 320,
              child: EmptyState(
                icon: Icons.check_circle_outline,
                title: 'Докупать нечего',
                message: 'Нет ячеек со статусом «Мало» или «Пусто».',
              ),
            )
          else
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: _PurchaseTile(line: line, app: app),
              ),
        ],
      ),
    );
  }

  Future<void> _share(
    BuildContext context,
    List<PurchaseLine> lines,
    DateTime now,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await Share.share(
        buildPurchaseText(lines, now),
        subject: 'Список закупки ModuStock',
      );
    } on Exception catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(userMessage(e))));
    }
  }

  Future<void> _copy(
    BuildContext context,
    List<PurchaseLine> lines,
    DateTime now,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(
      ClipboardData(text: buildPurchaseText(lines, now)),
    );
    messenger.showSnackBar(
      const SnackBar(content: Text('Список скопирован')),
    );
  }
}

class _PurchaseTile extends StatelessWidget {
  const _PurchaseTile({required this.line, required this.app});

  final PurchaseLine line;
  final AppController app;

  Future<void> _toggle(BuildContext context, bool value) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await app.setOrdered(line.cellId, ordered: value);
    } on Exception catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(userMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final variant = theme.colorScheme.onSurfaceVariant;
    final mark = line.orderMark;
    final canMark = app.permissions?.canMarkOrdered ?? false;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(line.name, style: theme.textTheme.titleMedium),
              ),
              const SizedBox(width: AppSpacing.sm),
              StatusChip(status: line.status),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Сейчас ${line.count} ${line.unit}, минимум ${line.minStock}',
            style: theme.textTheme.bodyMedium?.copyWith(color: variant),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Докупить: ${line.recommended} ${line.unit}',
            style: theme.textTheme.titleMedium,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Заказано'),
            subtitle: mark == null
                ? null
                : Text(
                    '${mark.orderedBy.label}, ${formatDateTime(mark.orderedAt)}',
                  ),
            value: line.ordered,
            onChanged: canMark
                ? (value) => unawaited(_toggle(context, value))
                : null,
          ),
        ],
      ),
    );
  }
}
