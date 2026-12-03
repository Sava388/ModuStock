import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class EquipmentScreen extends StatelessWidget {
  const EquipmentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Оборудование')),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        itemCount: state.equipment.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, index) {
          final item = state.equipment[index];
          final warning = item.daysUntilService <= 3 || item.missingMaterials.isNotEmpty;
          return Card(child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.precision_manufacturing_outlined, color: warning ? AppColors.yellow : AppColors.green),
                const SizedBox(width: 10),
                Expanded(child: Text(item.name, style: Theme.of(context).textTheme.titleMedium)),
                StatusBadge(status: warning ? CellStatus.low : CellStatus.normal),
              ]),
              const SizedBox(height: 16),
              Text('До обслуживания: ${item.daysUntilService} дн.', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text('Расходники: ${item.requiredMaterials.join(', ')}', style: const TextStyle(color: AppColors.muted)),
              if (item.missingMaterials.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('Не хватает: ${item.missingMaterials.join(', ')}', style: const TextStyle(color: AppColors.red)),
              ],
              const SizedBox(height: 14),
              OutlinedButton.icon(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Заявка на обслуживание создана'))), icon: const Icon(Icons.build_outlined), label: const Text('Создать заявку')),
            ]),
          ));
        },
      ),
    );
  }
}
