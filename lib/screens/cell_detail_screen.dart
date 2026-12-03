import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'calibration_screen.dart';
import 'history_screen.dart';

class CellDetailScreen extends StatelessWidget {
  const CellDetailScreen({super.key, required this.cellId});
  final String cellId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final cell = state.cellById(cellId);
    final recent = state.operations.where((o) => o.cellId == cellId).take(3).toList();
    return Scaffold(
      appBar: AppBar(title: Text(cell.name)),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(cell.id, style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 5),
              Text(cell.location, style: Theme.of(context).textTheme.titleMedium),
            ])),
            StatusBadge(status: cell.status),
          ]),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: statusBackground(cell.status), borderRadius: BorderRadius.circular(20)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Текущий остаток', style: TextStyle(color: statusColor(cell.status))),
              const SizedBox(height: 5),
              Text(
                '${cell.type == AccountingType.weight && cell.unit == 'шт.' ? '≈ ' : ''}${AppState.formatAmount(cell.current)} ${cell.unit}',
                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()]),
              ),
              const SizedBox(height: 6),
              Text('Минимум: ${AppState.formatAmount(cell.minimum)} ${cell.unit} · обновлено ${timeAgo(cell.updatedAt)}', style: const TextStyle(color: AppColors.muted)),
            ]),
          ),
          const SizedBox(height: 16),
          Card(child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              _InfoRow(label: 'Тип учёта', value: typeLabel(cell.type)),
              if (cell.type == AccountingType.weight) ...[
                const Divider(height: 26),
                _InfoRow(label: 'Вес тары', value: '${AppState.formatAmount(cell.tareWeight ?? 0)} г'),
                const Divider(height: 26),
                _InfoRow(label: 'Текущий вес', value: '${AppState.formatAmount(cell.totalWeight ?? 0)} г'),
                const Divider(height: 26),
                _InfoRow(label: 'Вес единицы', value: '${AppState.formatAmount(cell.unitWeight ?? 0)} г'),
              ],
            ]),
          )),
          const SizedBox(height: 16),
          if (cell.type == AccountingType.qr)
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: cell.current >= 1 ? () => state.changeQrStock(cellId, -1) : null, child: const Text('Взять 1'))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton(onPressed: cell.current >= 5 ? () => state.changeQrStock(cellId, -5) : null, child: const Text('Взять 5'))),
              const SizedBox(width: 8),
              Expanded(child: FilledButton.tonal(onPressed: () => state.changeQrStock(cellId, 1), child: const Text('Вернуть'))),
            ])
          else
            Row(children: [
              Expanded(child: FilledButton.icon(onPressed: () => _showCorrection(context, state, cell), icon: const Icon(Icons.fact_check_outlined), label: const Text('Подтвердить остаток'))),
              const SizedBox(width: 8),
              IconButton.outlined(tooltip: 'Пересчитать по весу', onPressed: () => _recalculate(context, state, cell), icon: const Icon(Icons.calculate_outlined)),
            ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
              onPressed: () {
                final added = state.addToPurchases(cellId);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(added ? 'Добавлено в список закупки' : 'Материал уже есть в закупках')));
              },
              icon: const Icon(Icons.add_shopping_cart), label: const Text('В закупку'),
            )),
            if (cell.type == AccountingType.weight && state.role != UserRole.employee) ...[
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CalibrationScreen(cellId: cellId))), icon: const Icon(Icons.tune), label: const Text('Калибровка'))),
            ],
          ]),
          const SizedBox(height: 26),
          SectionHeader(title: 'Последние операции', action: 'Вся история', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HistoryScreen(cellId: cellId)))),
          const SizedBox(height: 10),
          if (recent.isEmpty)
            const EmptyState(icon: Icons.history, title: 'История пуста', message: 'Новые операции появятся здесь автоматически.')
          else
            ...recent.map((op) => Card(child: ListTile(
              leading: Icon(_operationIcon(op.type), color: _operationColor(op.type)),
              title: Text(_operationTitle(op)),
              subtitle: Text('${timeAgo(op.date)} · ${op.source}'),
              trailing: Text('${op.amount > 0 ? '+' : ''}${AppState.formatAmount(op.amount)}', style: TextStyle(color: _operationColor(op.type), fontWeight: FontWeight.w700)),
            ))),
        ]),
      ),
    );
  }

  void _showCorrection(BuildContext context, AppState state, StockCell cell) {
    final controller = TextEditingController(text: AppState.formatAmount(cell.current));
    String reason = 'Пересчитал вручную';
    showModalBottomSheet<void>(
      context: context, showDragHandle: true, isScrollControlled: true,
      builder: (context) => StatefulBuilder(builder: (context, setSheetState) => SafeArea(child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Проверка остатка', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text('Система определила: ${AppState.formatAmount(cell.current)} ${cell.unit}', style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 18),
          TextField(controller: controller, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: 'Точное количество, ${cell.unit}')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: reason, decoration: const InputDecoration(labelText: 'Причина'),
            items: ['Пересчитал вручную', 'Испорченные детали', 'Пересыпали в другую тару', 'Ошибка датчика'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => setSheetState(() => reason = v ?? reason),
          ),
          const SizedBox(height: 18),
          FilledButton(onPressed: () {
            final value = double.tryParse(controller.text.replaceAll(',', '.'));
            if (value == null) return;
            state.correctStock(cell.id, value, reason);
            Navigator.pop(context);
          }, child: const Text('Сохранить точный остаток')),
          const SizedBox(height: 8),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Оставить как есть')),
        ]),
      ))),
    ).whenComplete(controller.dispose);
  }

  void _recalculate(BuildContext context, AppState state, StockCell cell) {
    if (cell.totalWeight == null || cell.tareWeight == null || cell.unitWeight == null || cell.unitWeight == 0) return;
    final value = ((cell.totalWeight! - cell.tareWeight!) / cell.unitWeight!).roundToDouble();
    state.correctStock(cell.id, value, 'Пересчитано по весу');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Расчёт обновлён: ${AppState.formatAmount(value)} ${cell.unit}')));
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: Text(label, style: const TextStyle(color: AppColors.muted))),
    Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()])),
  ]);
}

IconData _operationIcon(OperationType type) => switch (type) {
  OperationType.taken => Icons.arrow_upward,
  OperationType.added => Icons.add,
  OperationType.returned => Icons.keyboard_return,
  OperationType.correction => Icons.edit_outlined,
  OperationType.calibration => Icons.tune,
};
Color _operationColor(OperationType type) => switch (type) {
  OperationType.taken => AppColors.yellow,
  OperationType.added || OperationType.returned => AppColors.green,
  OperationType.correction => AppColors.blue,
  OperationType.calibration => AppColors.muted,
};
String _operationTitle(StockOperation op) => switch (op.type) {
  OperationType.taken => 'Взято ${AppState.formatAmount(op.amount.abs())}',
  OperationType.added => 'Добавлено ${AppState.formatAmount(op.amount.abs())}',
  OperationType.returned => 'Возвращено ${AppState.formatAmount(op.amount.abs())}',
  OperationType.correction => 'Остаток скорректирован',
  OperationType.calibration => 'Калибровка выполнена',
};
