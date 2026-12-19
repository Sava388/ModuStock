import 'dart:async';

import 'package:flutter/material.dart';

import '../models/cell_snapshot.dart';
import '../models/event.dart';
import '../models/measurement.dart';
import '../models/permissions.dart';
import '../models/stock_status.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_tokens.dart';
import '../theme/status_style.dart';
import '../utils/calculations.dart';
import '../utils/format.dart';
import '../widgets/count_chart.dart';
import '../widgets/count_with_error.dart';
import '../widgets/event_tile.dart';
import '../widgets/primary_button.dart';
import '../widgets/section_header.dart';
import '../widgets/state_views.dart';
import '../widgets/status_chip.dart';
import '../widgets/surface_card.dart';
import 'cell_actions.dart';
import 'sample_calibration_screen.dart';

/// Период графика на карточке ячейки.
enum _ChartPeriod {
  thirtyMinutes('30 мин', Duration(minutes: 30)),
  hour('1 час', Duration(hours: 1)),
  all('Всё', null);

  const _ChartPeriod(this.label, this.window);

  final String label;
  final Duration? window;
}

/// Карточка ячейки: количество, вес, график, события и действия по роли.
class CellDetailsScreen extends StatefulWidget {
  const CellDetailsScreen({super.key, required this.cellId});

  final String cellId;

  @override
  State<CellDetailsScreen> createState() => _CellDetailsScreenState();
}

class _CellDetailsScreenState extends State<CellDetailsScreen> {
  _ChartPeriod _period = _ChartPeriod.all;
  Future<List<Measurement>>? _history;
  Future<List<Event>>? _events;
  String _loadKey = '';

  String _keyFor(AppController app) =>
      '${app.data.lastUpdatedAt?.millisecondsSinceEpoch}|${_period.name}';

  void _reload(AppController app) {
    final window = _period.window;
    _loadKey = _keyFor(app);
    _history = app.data.source.fetchMeasurementHistory(
      widget.cellId,
      since: window == null ? null : app.now().subtract(window),
      limit: 120,
    );
    _events = app.data.source.fetchEvents(cellId: widget.cellId, limit: 5);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    if (_history == null || _keyFor(app) != _loadKey) {
      _reload(app);
    }
  }

  void _selectPeriod(_ChartPeriod period) {
    setState(() {
      _period = period;
      _reload(AppScope.of(context));
    });
  }

  CellSnapshot? _find(AppController app) {
    for (final item in app.data.snapshots(app.now())) {
      if (item.cell.id == widget.cellId) return item;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final snapshot = _find(app);
    final permissions = app.permissions;
    if (snapshot == null || permissions == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ячейка')),
        body: const EmptyState(
          icon: Icons.search_off,
          title: 'Ячейка не найдена',
          message: 'Возможно, данные ещё не загружены.',
        ),
      );
    }
    final now = app.now();
    return Scaffold(
      appBar: AppBar(title: Text(snapshot.cell.name)),
      body: RefreshIndicator(
        onRefresh: app.data.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _SummaryCard(snapshot: snapshot, now: now),
            const SizedBox(height: AppSpacing.md),
            if (snapshot.hasAccuracyWarning) ...[
              const _AccuracyWarning(),
              const SizedBox(height: AppSpacing.md),
            ],
            _Actions(snapshot: snapshot, permissions: permissions),
            const SectionHeader('Вес'),
            _WeightCard(snapshot: snapshot, now: now),
            const SectionHeader('График количества'),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final period in _ChartPeriod.values)
                  ChoiceChip(
                    label: Text(period.label),
                    selected: period == _period,
                    onSelected: (_) => _selectPeriod(period),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            FutureBuilder<List<Measurement>>(
              future: _history,
              builder: (context, result) {
                if (result.hasError) {
                  return const Text('Не удалось загрузить график');
                }
                final data = result.data;
                if (data == null) {
                  return const SizedBox(
                    height: 120,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                return CountChart(cell: snapshot.cell, measurements: data);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            const _ChartLegend(),
            const SectionHeader('Последние события'),
            FutureBuilder<List<Event>>(
              future: _events,
              builder: (context, result) {
                if (result.hasError) {
                  return const Text('Не удалось загрузить события');
                }
                final events = result.data;
                if (events == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (events.isEmpty) {
                  return const Text('Событий пока нет');
                }
                return Column(
                  children: [
                    for (final event in events)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: EventTile(event: event),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.snapshot, required this.now});

  final CellSnapshot snapshot;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final variant = theme.colorScheme.onSurfaceVariant;
    final cell = snapshot.cell;
    final style = statusStyleOf(snapshot.status, theme.brightness);
    final measurement = snapshot.measurement;
    final connected = snapshot.status != StockStatus.offline;
    final updated = measurement == null
        ? 'данных нет'
        : 'обновлено ${formatAgo(measurement.timestamp, now)}';
    final place = cell.location.isEmpty
        ? cell.material
        : '${cell.material} · ${cell.location}';
    return Semantics(
      label: '${cell.name}: ${snapshot.countLabel} ${cell.unit}, '
          'статус ${style.label}, $updated',
      child: SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    place,
                    style: theme.textTheme.bodyMedium?.copyWith(color: variant),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                StatusChip(status: snapshot.status),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                CountWithError(
                  snapshot: snapshot,
                  style:
                      theme.textTheme.headlineMedium?.copyWith(fontSize: 40),
                  errorStyle: theme.textTheme.titleLarge,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(cell.unit, style: theme.textTheme.titleMedium),
              ],
            ),
            if (snapshot.uncertainty > 0) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Диапазон: ${snapshot.countRangeLabel} ${cell.unit}',
                style: theme.textTheme.bodyMedium?.copyWith(color: variant),
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Минимальный запас: ${cell.minStock} ${cell.unit}',
              style: theme.textTheme.bodyMedium?.copyWith(color: variant),
            ),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: snapshot.progress,
                minHeight: 8,
                color: style.foreground,
                backgroundColor: style.background,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(
                  connected ? Icons.sensors : Icons.sensors_off,
                  size: 18,
                  color: variant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    updated,
                    style: theme.textTheme.bodySmall?.copyWith(color: variant),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AccuracyWarning extends StatelessWidget {
  const _AccuracyWarning();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = statusStyleOf(StockStatus.low, theme.brightness);
    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: style.foreground),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              'Деталь очень лёгкая (меньше ${formatNumber(lightPartThresholdG)} г): '
              'точность подсчёта по весу может быть низкой. '
              'Точность не проверена испытаниями.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.snapshot, required this.permissions});

  final CellSnapshot snapshot;
  final Permissions permissions;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        if (permissions.canMarkManual)
          PrimaryButton(
            label: 'Взял / положил',
            icon: Icons.edit_note,
            onPressed: () => unawaited(showManualMarkDialog(context, snapshot)),
          ),
        if (permissions.canEditMinStock)
          OutlinedButton.icon(
            onPressed: () => unawaited(showMinStockDialog(context, snapshot)),
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Минимальный запас'),
          ),
        if (permissions.canCalibrate) ...[
          OutlinedButton.icon(
            onPressed: () => unawaited(
              openSampleCalibration(context, snapshot.cell.id),
            ),
            icon: const Icon(Icons.scale_outlined),
            label: const Text('Калибровка по образцу'),
          ),
          OutlinedButton.icon(
            onPressed: () => unawaited(showCalibrationDialog(context, snapshot)),
            icon: const Icon(Icons.tune),
            label: const Text('Ввести вручную'),
          ),
          OutlinedButton.icon(
            onPressed: () => unawaited(showWeightErrorDialog(context, snapshot)),
            icon: const Icon(Icons.straighten),
            label: const Text('Погрешность веса'),
          ),
        ],
        if (permissions.canCorrectStock)
          OutlinedButton.icon(
            onPressed: () => unawaited(showCorrectionDialog(context, snapshot)),
            icon: const Icon(Icons.rule),
            label: const Text('Коррекция'),
          ),
      ],
    );
  }
}

class _WeightCard extends StatelessWidget {
  const _WeightCard({required this.snapshot, required this.now});

  final CellSnapshot snapshot;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final cell = snapshot.cell;
    final measurement = snapshot.measurement;
    final last = measurement == null
        ? '—'
        : '${formatDateTime(measurement.timestamp)} '
            '(${formatAgo(measurement.timestamp, now)})';
    return SurfaceCard(
      child: Column(
        children: [
          _InfoRow(
            'Вес лотка с деталями',
            measurement == null ? '—' : formatMass(measurement.weightG),
          ),
          _InfoRow('Тара (пустой лоток)', formatMass(cell.tareG)),
          _InfoRow(
            'Вес одной детали',
            '${formatNumber(cell.unitMassG, digits: 2)} г',
          ),
          _InfoRow(
            'Погрешность веса',
            cell.weightErrorG > 0
                ? '±${formatNumber(cell.weightErrorG, digits: 2)} г'
                : 'не задана',
          ),
          _InfoRow('Последнее измерение', last),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.xs,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.show_chart, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: AppSpacing.xs),
            Text('Количество', style: theme.textTheme.bodySmall),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.horizontal_rule, size: 18, color: theme.colorScheme.error),
            const SizedBox(width: AppSpacing.xs),
            Text('Минимальный запас', style: theme.textTheme.bodySmall),
          ],
        ),
      ],
    );
  }
}
