import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/cell_snapshot.dart';
import '../models/stock_status.dart';
import '../models/trial_record.dart';
import '../state/app_scope.dart';
import '../theme/app_tokens.dart';
import '../utils/error_message.dart';
import '../utils/format.dart';
import '../utils/trial_csv.dart';
import '../widgets/section_header.dart';
import '../widgets/state_views.dart';
import '../widgets/surface_card.dart';

/// «Испытания» (администратор): реальное количество против расчётного.
/// Записи хранятся в памяти и пропадают при выходе из приложения, поэтому
/// результаты нужно сразу экспортировать в CSV.
class TrialsScreen extends StatefulWidget {
  const TrialsScreen({super.key});

  @override
  State<TrialsScreen> createState() => _TrialsScreenState();
}

class _TrialsScreenState extends State<TrialsScreen> {
  final TextEditingController _real = TextEditingController();
  final List<TrialRecord> _records = [];
  String? _cellId;
  String? _error;

  @override
  void dispose() {
    _real.dispose();
    super.dispose();
  }

  void _addRecord(CellSnapshot snapshot) {
    final measurement = snapshot.measurement;
    if (measurement == null || snapshot.status == StockStatus.offline) {
      setState(
        () => _error = 'Нет свежего измерения. Проверьте связь с ячейкой',
      );
      return;
    }
    if (!measurement.stable) {
      setState(
        () => _error = 'Вес ещё меняется. Дождитесь стабильного показания',
      );
      return;
    }
    final real = int.tryParse(_real.text.trim());
    if (real == null || real < 0) {
      setState(
        () => _error = 'Введите реальное количество деталей целым числом',
      );
      return;
    }
    setState(() {
      _records.insert(
        0,
        TrialRecord(
          timestamp: measurement.timestamp,
          cellId: snapshot.cell.id,
          cellName: snapshot.cell.name,
          realCount: real,
          calculatedCount: snapshot.count,
          weightG: measurement.weightG,
          tareG: snapshot.cell.tareG,
          unitMassG: snapshot.cell.unitMassG,
          uncertainty: snapshot.uncertainty,
        ),
      );
      _real.clear();
      _error = null;
    });
  }

  String _csv() => trialsToCsv(_records.reversed.toList());

  Future<void> _share() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(_csv())]);
      await Share.shareXFiles(
        [XFile.fromData(bytes, mimeType: 'text/csv', name: 'modustock_trials.csv')],
        subject: 'Испытания ModuStock',
      );
    } on Exception catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(userMessage(e))));
    }
  }

  Future<void> _copy() async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: _csv()));
    messenger.showSnackBar(
      const SnackBar(content: Text('Таблица скопирована. Вставьте её в Excel или Таблицы')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    final variant = theme.colorScheme.onSurfaceVariant;
    final permissions = app.permissions;
    if (permissions == null || !permissions.canCalibrate) {
      return const EmptyState(
        icon: Icons.lock_outline,
        title: 'Нет доступа',
        message: 'Режим испытаний доступен администратору.',
      );
    }
    final snapshots = app.data.snapshots(app.now());
    if (snapshots.isEmpty) {
      return const EmptyState(
        icon: Icons.science_outlined,
        title: 'Нет ячеек',
        message: 'Дождитесь загрузки данных.',
      );
    }
    final selectedId = snapshots.any((s) => s.cell.id == _cellId)
        ? _cellId!
        : snapshots.first.cell.id;
    final selected = snapshots.firstWhere((s) => s.cell.id == selectedId);
    final measurement = selected.measurement;
    final stats = trialStats(_records);
    final error = _error;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(
          'Пересчитайте детали вручную, введите число и запишите измерение. '
          'Приложение сохранит расчётное количество и вес и посчитает ошибку.',
          style: theme.textTheme.bodyMedium?.copyWith(color: variant),
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButton<String>(
          isExpanded: true,
          value: selectedId,
          onChanged: (value) => setState(() {
            _cellId = value;
            _error = null;
          }),
          items: [
            for (final s in snapshots)
              DropdownMenuItem<String>(
                value: s.cell.id,
                child: Text(s.cell.name, overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Расчётное количество: ${selected.countLabel} ${selected.cell.unit}',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                measurement == null
                    ? 'Измерений нет'
                    : 'Вес: ${formatMass(measurement.weightG)}'
                        '${measurement.stable ? '' : ' (меняется)'}',
                style: theme.textTheme.bodyMedium?.copyWith(color: variant),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _real,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: 'Реальное количество деталей',
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              error,
              style: TextStyle(
                color: theme.colorScheme.error,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          onPressed: () => _addRecord(selected),
          icon: const Icon(Icons.add),
          label: const Text('Записать измерение'),
        ),
        const SectionHeader('Результаты'),
        if (_records.isEmpty)
          Text(
            'Записей пока нет.',
            style: theme.textTheme.bodyMedium?.copyWith(color: variant),
          )
        else ...[
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Записей: ${stats.count}', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Средняя ошибка: ${formatNumber(stats.meanAbsError, digits: 2)} шт.'
                  '${stats.meanAbsPercent == null ? '' : ' (${formatNumber(stats.meanAbsPercent!, digits: 1)} %)'}',
                  style: theme.textTheme.bodyMedium,
                ),
                Text(
                  'Максимальная ошибка: ${stats.maxAbsError} шт.',
                  style: theme.textTheme.bodyMedium,
                ),
                Text(
                  'Точных совпадений: ${stats.exactCount} из ${stats.count}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FilledButton.icon(
                onPressed: () => unawaited(_share()),
                icon: const Icon(Icons.share),
                label: const Text('Поделиться CSV'),
              ),
              OutlinedButton.icon(
                onPressed: () => unawaited(_copy()),
                icon: const Icon(Icons.copy),
                label: const Text('Копировать'),
              ),
              TextButton(
                onPressed: () => setState(_records.clear),
                child: const Text('Очистить'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final record in _records)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _RecordTile(record: record),
            ),
        ],
      ],
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.record});

  final TrialRecord record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final variant = theme.colorScheme.onSurfaceVariant;
    final percent = record.errorPercent;
    final percentText =
        percent == null ? '' : ' (${formatNumber(percent, digits: 1)} %)';
    final signed = record.error > 0 ? '+${record.error}' : '${record.error}';
    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(record.cellName, style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Реально ${record.realCount}, расчёт ${record.calculatedCount}, '
            'ошибка $signed$percentText',
            style: theme.textTheme.bodyMedium,
          ),
          Text(
            '${formatDateTime(record.timestamp)} · '
            '${record.withinUncertainty ? 'в пределах погрешности' : 'вне погрешности'}',
            style: theme.textTheme.bodySmall?.copyWith(color: variant),
          ),
        ],
      ),
    );
  }
}
