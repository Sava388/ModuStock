import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

Color statusColor(CellStatus status) => switch (status) {
  CellStatus.normal => AppColors.green,
  CellStatus.low => AppColors.yellow,
  CellStatus.critical => AppColors.red,
};

Color statusBackground(CellStatus status) => switch (status) {
  CellStatus.normal => AppColors.greenDark,
  CellStatus.low => AppColors.yellowDark,
  CellStatus.critical => AppColors.redDark,
};

String statusLabel(CellStatus status) => switch (status) {
  CellStatus.normal => 'В норме',
  CellStatus.low => 'Заканчивается',
  CellStatus.critical => 'Критично',
};

String typeLabel(AccountingType type) => switch (type) {
  AccountingType.weight => 'Весовой',
  AccountingType.qr => 'QR',
  AccountingType.manual => 'Ручной',
};

String timeAgo(DateTime date) {
  final d = DateTime.now().difference(date);
  if (d.inMinutes < 1) return 'только что';
  if (d.inMinutes < 60) return '${d.inMinutes} мин назад';
  if (d.inHours < 24) return '${d.inHours} ч назад';
  return '${d.inDays} дн назад';
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});
  final CellStatus status;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Статус: ${statusLabel(status)}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: statusBackground(status), borderRadius: BorderRadius.circular(100)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: statusColor(status), shape: BoxShape.circle)),
          const SizedBox(width: 7),
          Text(statusLabel(status), style: TextStyle(color: statusColor(status), fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.action, this.onTap});
  final String title;
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      if (action != null) TextButton(onPressed: onTap, child: Text(action!)),
    ],
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.actionLabel, this.onAction});
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 48, color: AppColors.muted),
        const SizedBox(height: 16),
        Text(title, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(message, style: const TextStyle(color: AppColors.muted), textAlign: TextAlign.center),
        if (actionLabel != null) ...[
          const SizedBox(height: 20),
          FilledButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ]),
    ),
  );
}

class CellCard extends StatelessWidget {
  const CellCard({super.key, required this.cell, required this.onTap});
  final StockCell cell;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ignore: non_const_argument_for_const_parameter
            Icon(IconData(cell.iconCode, fontFamily: 'MaterialIcons'), color: AppColors.muted, size: 25),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(cell.name, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 3),
              Text('${cell.id} · ${cell.location}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ])),
            StatusBadge(status: cell.status),
          ]),
          const SizedBox(height: 18),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Остаток', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted)),
              const SizedBox(height: 2),
              Text(
                '${cell.type == AccountingType.weight && cell.unit == 'шт.' ? '≈ ' : ''}${AppState.formatAmount(cell.current)} ${cell.unit}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
              ),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('Мин. ${AppState.formatAmount(cell.minimum)} ${cell.unit}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 4),
              Text(timeAgo(cell.updatedAt), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ]),
          ]),
        ]),
      ),
    ),
  );
}

class MetricCard extends StatelessWidget {
  const MetricCard({super.key, required this.label, required this.value, required this.color, required this.icon});
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: color, size: 21),
      const Spacer(),
      TweenAnimationBuilder<double>(
        tween: Tween(end: value.toDouble()), duration: const Duration(milliseconds: 450),
        builder: (_, v, __) => Text(v.round().toString(), style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
      ),
      Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
    ]),
  );
}

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(
      width: 38, height: 38,
      decoration: BoxDecoration(color: AppColors.green, borderRadius: BorderRadius.circular(11)),
      child: const Icon(Icons.inventory_2_outlined, color: Color(0xFF082112), size: 22),
    ),
    if (!compact) ...[
      const SizedBox(width: 11),
      const Text('ModuStock', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
    ],
  ]);
}
