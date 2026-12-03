import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, this.cellId});
  final String? cellId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final operations = cellId == null ? state.operations : state.operations.where((o) => o.cellId == cellId).toList();
    final title = cellId == null ? 'История' : 'История: ${state.cellById(cellId!).name}';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: operations.isEmpty
          ? const EmptyState(icon: Icons.history, title: 'История пуста', message: 'Операции появятся после изменения остатков.')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              itemCount: operations.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, index) {
                final op = operations[index];
                final cell = state.cellById(op.cellId);
                return Card(child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(_label(op.type), style: Theme.of(context).textTheme.titleMedium)),
                      Text(timeAgo(op.date), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ]),
                    if (cellId == null) ...[
                      const SizedBox(height: 4),
                      Text('${cell.name} · ${cell.id}', style: const TextStyle(color: AppColors.muted)),
                    ],
                    const SizedBox(height: 12),
                    Text('Было: ${AppState.formatAmount(op.oldValue)} → Стало: ${AppState.formatAmount(op.newValue)} ${cell.unit}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text('${op.source} · ${op.user}${op.note != null ? ' · ${op.note}' : ''}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  ]),
                ));
              },
            ),
    );
  }

  String _label(OperationType type) => switch (type) {
    OperationType.taken => 'Материал взят',
    OperationType.added => 'Материал добавлен',
    OperationType.returned => 'Материал возвращён',
    OperationType.correction => 'Ручная корректировка',
    OperationType.calibration => 'Калибровка',
  };
}
