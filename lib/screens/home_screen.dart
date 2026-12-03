import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'app_shell.dart';
import 'cell_detail_screen.dart';
import 'new_cell_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final risky = state.cells.where((c) => c.status != CellStatus.normal).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('ModuStock'),
        actions: [
          IconButton(
            tooltip: 'Сканировать QR-код',
            onPressed: () => _scanQr(context, state),
            icon: const Icon(Icons.qr_code_scanner),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              sliver: SliverList(delegate: SliverChildListDelegate([
                Text('Привет, ${state.userName}', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 6),
                const Text('Вот что происходит с материалами сейчас.', style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 22),
                GridView.count(
                  crossAxisCount: MediaQuery.sizeOf(context).width >= 650 ? 4 : 2,
                  mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.35,
                  shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                  children: [
                    MetricCard(label: 'Всего ячеек', value: state.cells.length, color: AppColors.blue, icon: Icons.inventory_2_outlined),
                    MetricCard(label: 'В норме', value: state.normalCount, color: AppColors.green, icon: Icons.check_circle_outline),
                    MetricCard(label: 'Заканчивается', value: state.lowCount, color: AppColors.yellow, icon: Icons.timelapse),
                    MetricCard(label: 'Критично', value: state.criticalCount, color: AppColors.red, icon: Icons.error_outline),
                  ],
                ),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: FilledButton.icon(onPressed: () => _scanQr(context, state), icon: const Icon(Icons.qr_code_scanner), label: const Text('Сканировать QR'))),
                  if (state.role != UserRole.employee) ...[
                    const SizedBox(width: 10),
                    IconButton.filledTonal(tooltip: 'Добавить ячейку', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewCellScreen())), icon: const Icon(Icons.add)),
                  ],
                ]),
                const SizedBox(height: 26),
                SectionHeader(title: 'Требует внимания', action: 'Все ячейки', onTap: () => TabContext.of(context).onOpenTab(1)),
                const SizedBox(height: 12),
                if (risky.isEmpty)
                  const EmptyState(icon: Icons.task_alt, title: 'Всё в порядке', message: 'Критических остатков сейчас нет.')
                else
                  ...risky.map((cell) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: CellCard(cell: cell, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CellDetailScreen(cellId: cell.id)))),
                  )),
                const SizedBox(height: 14),
                SectionHeader(title: 'Последние уведомления', action: 'Открыть', onTap: () => TabContext.of(context).onOpenTab(2)),
                const SizedBox(height: 10),
                ...state.notifications.take(3).map((n) => Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                    leading: Icon(n.kind == CellStatus.critical ? Icons.error_outline : Icons.notifications_active_outlined, color: statusColor(n.kind)),
                    title: Text(n.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(timeAgo(n.createdAt)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CellDetailScreen(cellId: n.cellId))),
                  ),
                )),
              ])),
            ),
          ],
        ),
      ),
    );
  }

  void _scanQr(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context, showDragHandle: true,
      builder: (context) => SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.qr_code_2, size: 82, color: AppColors.green),
          const SizedBox(height: 12),
          Text('Демо-сканер QR', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('В MVP выберите ячейку — это имитирует результат сканирования.', style: TextStyle(color: AppColors.muted), textAlign: TextAlign.center),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: 'Найденная ячейка'),
            items: state.cells.map((c) => DropdownMenuItem(value: c.id, child: Text('${c.id} · ${c.name}'))).toList(),
            onChanged: (id) {
              if (id == null) return;
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => CellDetailScreen(cellId: id)));
            },
          ),
        ]),
      )),
    );
  }
}
