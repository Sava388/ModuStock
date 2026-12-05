import 'package:flutter/material.dart';

import '../models/event.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../state/filter_controller.dart';
import '../theme/app_tokens.dart';
import '../utils/error_message.dart';
import '../widgets/event_tile.dart';
import '../widgets/state_views.dart';

/// «История»: события с фильтрами по ячейке и периоду.
class EventsHistoryScreen extends StatefulWidget {
  const EventsHistoryScreen({super.key});

  @override
  State<EventsHistoryScreen> createState() => _EventsHistoryScreenState();
}

class _EventsHistoryScreenState extends State<EventsHistoryScreen> {
  Future<List<Event>>? _future;
  String _key = '';

  String _keyFor(AppController app) =>
      '${app.filters.historyCellId}|${app.filters.historyPeriod.name}|'
      '${app.data.lastUpdatedAt?.millisecondsSinceEpoch}';

  void _load(AppController app) {
    final window = app.filters.historyPeriod.window;
    _key = _keyFor(app);
    _future = app.data.source.fetchEvents(
      cellId: app.filters.historyCellId,
      from: window == null ? null : app.now().subtract(window),
      limit: 200,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    if (_future == null || _keyFor(app) != _key) {
      _load(app);
    }
  }

  String _periodLabel(HistoryPeriod period) => switch (period) {
        HistoryPeriod.all => 'Всё время',
        HistoryPeriod.day => '24 часа',
        HistoryPeriod.week => '7 дней',
      };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final filters = app.filters;
    final snapshots = app.data.snapshots(app.now());
    final names = {for (final s in snapshots) s.cell.id: s.cell.name};
    final selected =
        names.containsKey(filters.historyCellId) ? filters.historyCellId : null;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButton<String?>(
                isExpanded: true,
                value: selected,
                onChanged: filters.setHistoryCell,
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Все ячейки'),
                  ),
                  for (final snapshot in snapshots)
                    DropdownMenuItem<String?>(
                      value: snapshot.cell.id,
                      child: Text(
                        snapshot.cell.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final period in HistoryPeriod.values)
                    ChoiceChip(
                      label: Text(_periodLabel(period)),
                      selected: filters.historyPeriod == period,
                      onSelected: (_) => filters.setHistoryPeriod(period),
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(child: _buildList(app, names)),
      ],
    );
  }

  Widget _buildList(AppController app, Map<String, String> names) {
    final filters = app.filters;
    return FutureBuilder<List<Event>>(
      future: _future,
      builder: (context, result) {
        final error = result.error;
        if (error != null) {
          return ErrorState(
            message: userMessage(error),
            onRetry: () => setState(() => _load(app)),
          );
        }
        final events = result.data;
        if (events == null) return const LoadingList();
        if (events.isEmpty) {
          return EmptyState(
            icon: Icons.history,
            title: 'Событий нет',
            message: 'Попробуйте другой период или ячейку.',
            actionLabel: 'Сбросить фильтры',
            onAction: filters.clearHistoryFilters,
          );
        }
        return RefreshIndicator(
          onRefresh: app.data.refresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: events.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final event = events[index];
              return EventTile(event: event, cellName: names[event.cellId]);
            },
          ),
        );
      },
    );
  }
}
