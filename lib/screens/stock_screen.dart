import 'dart:async';

import 'package:flutter/material.dart';

import '../models/stock_status.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../state/data_controller.dart';
import '../state/filter_controller.dart';
import '../theme/app_tokens.dart';
import '../theme/status_style.dart';
import '../utils/stock_filters.dart';
import '../widgets/cell_card.dart';
import '../widgets/state_views.dart';
import '../widgets/surface_card.dart';
import 'cell_details_screen.dart';

/// «Остатки»: сводка, поиск, фильтр по статусу, сортировка, список ячеек.
class StockScreen extends StatefulWidget {
  const StockScreen({super.key});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  final TextEditingController _search = TextEditingController();
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _search.text = AppScope.of(context).filters.query;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final data = app.data;
    switch (data.state) {
      case DataLoadState.loading:
        return const LoadingList();
      case DataLoadState.error:
        return ErrorState(
          message: data.errorMessage ?? 'Не удалось загрузить данные',
          onRetry: () => unawaited(data.retry()),
        );
      case DataLoadState.ready:
        return _buildReady(context, app);
    }
  }

  Widget _buildReady(BuildContext context, AppController app) {
    final data = app.data;
    final filters = app.filters;
    final now = app.now();
    final all = data.snapshots(now);
    final items = filterAndSortSnapshots(
      all,
      query: filters.query,
      status: filters.status,
      sort: filters.sort,
    );
    final summary = summarizeSnapshots(all);
    return RefreshIndicator(
      onRefresh: data.refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: items.isEmpty ? 2 : items.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _Header(summary: summary, filters: filters, search: _search);
          }
          if (items.isEmpty) {
            return all.isEmpty
                ? const EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'Ячеек пока нет',
                    message:
                        'Данные ещё не получены. Потяните вниз, чтобы обновить.',
                  )
                : EmptyState(
                    icon: Icons.search_off,
                    title: 'Ничего не найдено',
                    message: 'Измените поиск или фильтр по статусу.',
                    actionLabel: 'Сбросить',
                    onAction: () {
                      filters.clearStockFilters();
                      _search.clear();
                    },
                  );
          }
          final snapshot = items[index - 1];
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: CellCard(
              snapshot: snapshot,
              now: now,
              ordered: data.orderMarkFor(snapshot.cell.id) != null,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CellDetailsScreen(cellId: snapshot.cell.id),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.summary,
    required this.filters,
    required this.search,
  });

  final StockSummary summary;
  final FilterController filters;
  final TextEditingController search;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final variant = theme.colorScheme.onSurfaceVariant;
    StatusStyle styleOf(StockStatus status) =>
        statusStyleOf(status, brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - AppSpacing.sm) / 2;
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _StatTile(
                  width: width,
                  label: 'Всего ячеек',
                  value: summary.total,
                  icon: Icons.inventory_2_outlined,
                  color: variant,
                ),
                _StatTile(
                  width: width,
                  label: 'Мало',
                  value: summary.low,
                  icon: styleOf(StockStatus.low).icon,
                  color: styleOf(StockStatus.low).foreground,
                ),
                _StatTile(
                  width: width,
                  label: 'Пусто',
                  value: summary.empty,
                  icon: styleOf(StockStatus.empty).icon,
                  color: styleOf(StockStatus.empty).foreground,
                ),
                _StatTile(
                  width: width,
                  label: 'Нет связи',
                  value: summary.offline,
                  icon: styleOf(StockStatus.offline).icon,
                  color: styleOf(StockStatus.offline).foreground,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        TextField(
          controller: search,
          onChanged: filters.setQuery,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Поиск: название, материал, место',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: ChoiceChip(
                  label: const Text('Все'),
                  selected: filters.status == null,
                  onSelected: (_) => filters.setStatus(null),
                ),
              ),
              for (final status in StockStatus.values)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    avatar: Icon(
                      styleOf(status).icon,
                      size: 18,
                      color: styleOf(status).foreground,
                    ),
                    label: Text(styleOf(status).label),
                    selected: filters.status == status,
                    onSelected: (_) => filters.setStatus(
                      filters.status == status ? null : status,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            Text('Сортировка:', style: theme.textTheme.bodyMedium),
            DropdownButton<StockSort>(
              value: filters.sort,
              onChanged: (value) {
                if (value != null) filters.setSort(value);
              },
              items: const [
                DropdownMenuItem<StockSort>(
                  value: StockSort.status,
                  child: Text('По статусу'),
                ),
                DropdownMenuItem<StockSort>(
                  value: StockSort.name,
                  child: Text('По названию'),
                ),
                DropdownMenuItem<StockSort>(
                  value: StockSort.count,
                  child: Text('По количеству'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final double width;
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: width,
      child: Semantics(
        label: '$label: $value',
        excludeSemantics: true,
        child: SurfaceCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$value', style: theme.textTheme.titleLarge),
                    Text(
                      label,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
