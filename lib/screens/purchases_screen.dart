import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class PurchasesScreen extends StatelessWidget {
  const PurchasesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Список закупки'),
        actions: [IconButton(tooltip: 'Добавить материал', onPressed: () => _showAdd(context, state), icon: const Icon(Icons.add))],
      ),
      body: state.purchases.isEmpty
          ? EmptyState(icon: Icons.shopping_cart_outlined, title: 'Список пуст', message: 'Добавляйте материалы из карточек ячеек или уведомлений.', actionLabel: 'Добавить материал', onAction: () => _showAdd(context, state))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              itemCount: state.purchases.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, index) => _PurchaseCard(item: state.purchases[index]),
            ),
    );
  }

  void _showAdd(BuildContext context, AppState state) {
    String? cellId;
    final qty = TextEditingController(text: '10');
    showModalBottomSheet<void>(
      context: context, showDragHandle: true, isScrollControlled: true,
      builder: (context) => StatefulBuilder(builder: (context, setSheetState) => SafeArea(child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Добавить в закупку', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: 'Материал'),
            items: state.cells.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
            onChanged: (v) => setSheetState(() => cellId = v),
          ),
          const SizedBox(height: 12),
          TextField(controller: qty, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Количество')),
          const SizedBox(height: 18),
          FilledButton(onPressed: cellId == null ? null : () {
            state.addToPurchases(cellId!, quantity: double.tryParse(qty.text.replaceAll(',', '.')) ?? 1);
            Navigator.pop(context);
          }, child: const Text('Добавить')),
        ]),
      ))),
    ).whenComplete(qty.dispose);
  }
}

class _PurchaseCard extends StatelessWidget {
  const _PurchaseCard({required this.item});
  final PurchaseItem item;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final color = item.priority == PurchasePriority.urgent ? AppColors.red : AppColors.yellow;
    return Card(child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 9),
          Expanded(child: Text(item.material, style: Theme.of(context).textTheme.titleMedium)),
          PopupMenuButton<String>(
            onSelected: (value) { if (value == 'delete') state.removePurchase(item); },
            itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Удалить'))],
          ),
        ]),
        Text('${AppState.formatAmount(item.quantity)} ${item.unit}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
        const SizedBox(height: 6),
        Text('Добавил: ${item.addedBy} · ${timeAgo(item.createdAt)}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 14),
        DropdownButtonFormField<PurchaseStatus>(
          initialValue: item.status,
          decoration: const InputDecoration(labelText: 'Статус'),
          items: const [
            DropdownMenuItem(value: PurchaseStatus.needToBuy, child: Text('Нужно купить')),
            DropdownMenuItem(value: PurchaseStatus.ordered, child: Text('Заказано')),
            DropdownMenuItem(value: PurchaseStatus.bought, child: Text('Куплено')),
          ],
          onChanged: (v) { if (v != null) state.updatePurchaseStatus(item, v); },
        ),
      ]),
    ));
  }
}
