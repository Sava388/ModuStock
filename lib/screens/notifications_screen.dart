import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'cell_detail_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Уведомления'),
        actions: [TextButton(onPressed: state.unreadNotifications > 0 ? state.markAllRead : null, child: const Text('Прочитать все'))],
      ),
      body: state.notifications.isEmpty
          ? const EmptyState(icon: Icons.notifications_none, title: 'Пока тихо', message: 'Система сообщит, когда материал будет заканчиваться.')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              itemCount: state.notifications.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, index) {
                final item = state.notifications[index];
                return Card(
                  color: item.isRead ? AppColors.surface : Color.alphaBlend(statusColor(item.kind).withValues(alpha: 0.055), AppColors.surface),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(item.kind == CellStatus.critical ? Icons.error_outline : Icons.notifications_active_outlined, color: statusColor(item.kind)),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(item.title, style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 5),
                          Text(item.message, style: const TextStyle(color: AppColors.muted)),
                        ])),
                        if (!item.isRead) Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.green, shape: BoxShape.circle)),
                      ]),
                      const SizedBox(height: 14),
                      Text(timeAgo(item.createdAt), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      const SizedBox(height: 12),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        FilledButton.tonalIcon(
                          onPressed: () {
                            final added = state.addToPurchases(item.cellId);
                            state.markNotificationRead(item);
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(added ? 'Добавлено в закупку' : 'Уже находится в закупках')));
                          },
                          icon: const Icon(Icons.add_shopping_cart), label: const Text('В закупку'),
                        ),
                        OutlinedButton(onPressed: () {
                          state.markNotificationRead(item);
                          Navigator.push(context, MaterialPageRoute(builder: (_) => CellDetailScreen(cellId: item.cellId)));
                        }, child: const Text('Открыть ячейку')),
                      ]),
                    ]),
                  ),
                );
              },
            ),
    );
  }
}
