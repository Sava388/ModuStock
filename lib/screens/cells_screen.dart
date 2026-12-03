import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'cell_detail_screen.dart';
import 'new_cell_screen.dart';

class CellsScreen extends StatelessWidget {
  const CellsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои ячейки'),
        actions: [
          if (state.role != UserRole.employee)
            IconButton(tooltip: 'Добавить ячейку', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewCellScreen())), icon: const Icon(Icons.add)),
          IconButton(tooltip: 'Сбросить фильтры', onPressed: state.clearFilters, icon: const Icon(Icons.filter_alt_off_outlined)),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: TextField(
              onChanged: state.setSearch,
              decoration: const InputDecoration(hintText: 'Материал, ячейка или место', prefixIcon: Icon(Icons.search)),
            ),
          ),
          SizedBox(
            height: 45,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ChoiceChip(label: const Text('Все'), selected: state.selectedStatus == null, onSelected: (_) => state.setStatus(null)),
                const SizedBox(width: 8),
                ChoiceChip(label: const Text('Заканчиваются'), selected: state.selectedStatus == CellStatus.low, onSelected: (_) => state.setStatus(CellStatus.low)),
                const SizedBox(width: 8),
                ChoiceChip(label: const Text('Критичные'), selected: state.selectedStatus == CellStatus.critical, onSelected: (_) => state.setStatus(CellStatus.critical)),
                const SizedBox(width: 8),
                ActionChip(avatar: const Icon(Icons.tune, size: 18), label: const Text('Фильтры'), onPressed: () => _showFilters(context, state)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: state.filteredCells.isEmpty
                ? EmptyState(icon: Icons.search_off, title: 'Ничего не найдено', message: 'Измените запрос или сбросьте фильтры.', actionLabel: 'Сбросить фильтры', onAction: state.clearFilters)
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    itemCount: state.filteredCells.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final cell = state.filteredCells[index];
                      return CellCard(cell: cell, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CellDetailScreen(cellId: cell.id))));
                    },
                  ),
          ),
        ]),
      ),
    );
  }

  void _showFilters(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context, showDragHandle: true, isScrollControlled: true,
      builder: (context) => SafeArea(child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Фильтры', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            initialValue: state.selectedCategory,
            decoration: const InputDecoration(labelText: 'Категория'),
            items: state.categories.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => state.setCategory(v ?? 'Все'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: state.selectedLocation,
            decoration: const InputDecoration(labelText: 'Место'),
            items: state.locations.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => state.setLocation(v ?? 'Все'),
          ),
          const SizedBox(height: 18),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Показать результаты')),
        ]),
      )),
    );
  }
}
