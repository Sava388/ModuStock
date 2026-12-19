import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/cell_snapshot.dart';
import '../models/role.dart';
import '../models/stock_status.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_tokens.dart';
import '../utils/calculations.dart';
import '../utils/error_message.dart';
import '../utils/format.dart';
import '../widgets/state_views.dart';
import '../widgets/surface_card.dart';

/// Открывает мастер калибровки по образцу для ячейки.
Future<void> openSampleCalibration(BuildContext context, String cellId) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => SampleCalibrationScreen(cellId: cellId),
    ),
  );
}

/// Калибровка по образцу из трёх шагов:
/// 1) пустой лоток даёт тару;
/// 2) в лоток кладут N деталей, N вводят;
/// 3) масса одной детали = (вес образца − тара) / N, её показывают и сохраняют.
class SampleCalibrationScreen extends StatefulWidget {
  const SampleCalibrationScreen({super.key, required this.cellId});

  final String cellId;

  @override
  State<SampleCalibrationScreen> createState() =>
      _SampleCalibrationScreenState();
}

class _SampleCalibrationScreenState extends State<SampleCalibrationScreen> {
  final TextEditingController _tare = TextEditingController();
  final TextEditingController _count =
      TextEditingController(text: '$defaultCalibrationSampleCount');
  final TextEditingController _sample = TextEditingController();
  int _step = 0;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _tare.dispose();
    _count.dispose();
    _sample.dispose();
    super.dispose();
  }

  double? get _tareValue => parseDecimal(_tare.text);

  double? get _sampleValue => parseDecimal(_sample.text);

  int? get _countValue => int.tryParse(_count.text.trim());

  double? get _mass {
    final tare = _tareValue;
    final sample = _sampleValue;
    final n = _countValue;
    if (tare == null || sample == null || n == null) return null;
    return unitMassFromSample(
      sampleWeight: sample,
      tare: tare,
      sampleCount: n,
    );
  }

  String _problem() {
    final tare = _tareValue;
    final sample = _sampleValue;
    final n = _countValue;
    if (tare == null || sample == null) {
      return 'Введите числа в граммах, например 2,5';
    }
    if (n == null || n <= 0) {
      return 'Количество деталей в образце должно быть больше нуля';
    }
    if (tare < 0 || sample <= tare) {
      return 'Вес образца должен быть больше тары';
    }
    return 'Не удалось посчитать массу детали. Проверьте значения';
  }

  CellSnapshot? _snapshot(AppController app) {
    for (final item in app.data.snapshots(app.now())) {
      if (item.cell.id == widget.cellId) return item;
    }
    return null;
  }

  void _takeWeight(AppController app, TextEditingController target) {
    final snapshot = _snapshot(app);
    final measurement = snapshot?.measurement;
    if (snapshot == null ||
        measurement == null ||
        snapshot.status == StockStatus.offline) {
      setState(() => _error = 'Нет свежего измерения. Проверьте связь с ячейкой');
      return;
    }
    if (!measurement.stable) {
      setState(
        () => _error = 'Вес ещё меняется. Подождите стабильного показания',
      );
      return;
    }
    setState(() {
      target.text = formatNumber(measurement.weightG, digits: 2);
      _error = null;
    });
  }

  void _back() {
    setState(() {
      _error = null;
      _step -= 1;
    });
  }

  void _next() {
    final tare = _tareValue;
    final n = _countValue;
    final sample = _sampleValue;
    if (_step == 0) {
      if (tare == null || tare < 0) {
        setState(
          () => _error = 'Введите массу пустого лотка в граммах, например 40,5',
        );
        return;
      }
    } else if (_step == 1) {
      if (n == null || n <= 0) {
        setState(
          () => _error = 'Количество деталей должно быть больше нуля',
        );
        return;
      }
      if (sample == null) {
        setState(
          () => _error = 'Введите вес лотка с деталями в граммах',
        );
        return;
      }
      if (tare != null && sample <= tare) {
        setState(
          () => _error =
              'Вес с деталями должен быть больше тары. Проверьте шаг 1',
        );
        return;
      }
    }
    setState(() {
      _error = null;
      _step += 1;
    });
  }

  Future<void> _save(AppController app) async {
    final tare = _tareValue;
    final mass = _mass;
    if (tare == null || mass == null) {
      setState(() => _error = _problem());
      return;
    }
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await app.calibrate(
        cellId: widget.cellId,
        tareG: tare,
        unitMassG: mass,
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Калибровка сохранена: ${formatNumber(mass, digits: 3)} г на деталь',
          ),
        ),
      );
      if (mounted) navigator.pop();
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = userMessage(e);
      });
    }
  }

  String _liveText(CellSnapshot snapshot) {
    final measurement = snapshot.measurement;
    if (measurement == null) return 'Сейчас на весах: —';
    final changing = measurement.stable ? '' : ' (вес меняется)';
    return 'Сейчас на весах: ${formatMass(measurement.weightG)}$changing';
  }

  Widget _stepBody(AppController app, CellSnapshot snapshot, ThemeData theme) {
    final variant = theme.colorScheme.onSurfaceVariant;
    if (_step == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Шаг 1. Пустой лоток', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Уберите из лотка все детали и дождитесь, пока вес перестанет '
            'меняться. Затем нажмите «Взять текущий вес». Это масса тары.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _liveText(snapshot),
            style: theme.textTheme.bodyMedium?.copyWith(color: variant),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _tare,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Тара (пустой лоток), г',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: () => _takeWeight(app, _tare),
            icon: const Icon(Icons.scale_outlined),
            label: const Text('Взять текущий вес'),
          ),
        ],
      );
    }
    if (_step == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Шаг 2. Образец', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Положите в лоток известное число деталей (по умолчанию '
            '$defaultCalibrationSampleCount), введите это число и дождитесь '
            'стабильного веса.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _liveText(snapshot),
            style: theme.textTheme.bodyMedium?.copyWith(color: variant),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _count,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Деталей в образце, N',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _sample,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Вес лотка с деталями, г',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: () => _takeWeight(app, _sample),
            icon: const Icon(Icons.scale_outlined),
            label: const Text('Взять текущий вес'),
          ),
        ],
      );
    }
    return _resultBody(snapshot, theme);
  }

  Widget _resultBody(CellSnapshot snapshot, ThemeData theme) {
    final variant = theme.colorScheme.onSurfaceVariant;
    final tare = _tareValue;
    final sample = _sampleValue;
    final n = _countValue;
    final mass = _mass;
    if (tare == null || sample == null || n == null || mass == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Шаг 3. Результат', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(_problem(), style: theme.textTheme.bodyMedium),
        ],
      );
    }
    final measurement = snapshot.measurement;
    final preview = measurement == null
        ? null
        : calculateCount(
            weight: measurement.weightG,
            tare: tare,
            unitMass: mass,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Шаг 3. Масса одной детали', style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '(${formatNumber(sample, digits: 2)} − '
          '${formatNumber(tare, digits: 2)}) / $n',
          style: theme.textTheme.bodyMedium?.copyWith(color: variant),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${formatNumber(mass, digits: 3)} г',
          style: theme.textTheme.headlineMedium,
        ),
        if (isVeryLightPart(mass)) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Деталь очень лёгкая: точность подсчёта по весу может быть низкой.',
            style: theme.textTheme.bodyMedium,
          ),
        ],
        if (preview != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'По текущему весу получится $preview ${snapshot.cell.unit}.',
            style: theme.textTheme.bodyMedium?.copyWith(color: variant),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Нажмите «Сохранить», чтобы записать тару и массу детали в ячейку.',
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    final snapshot = _snapshot(app);
    final permissions = app.permissions;
    if (snapshot == null || permissions == null || !permissions.canCalibrate) {
      return Scaffold(
        appBar: AppBar(title: const Text('Калибровка по образцу')),
        body: const EmptyState(
          icon: Icons.lock_outline,
          title: 'Недоступно',
          message:
              'Калибровка доступна администратору, данные ячейки должны быть загружены.',
        ),
      );
    }
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: Text('Калибровка: ${snapshot.cell.name}')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text('Шаг ${_step + 1} из 3', style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (_step + 1) / 3,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SurfaceCard(child: _stepBody(app, snapshot, theme)),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 18,
                    color: theme.colorScheme.error,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      error,
                      style: TextStyle(
                        color: theme.colorScheme.error,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (_step > 0)
                OutlinedButton(
                  onPressed: _busy ? null : _back,
                  child: const Text('Назад'),
                ),
              if (_step < 2)
                FilledButton(onPressed: _next, child: const Text('Далее'))
              else
                FilledButton(
                  onPressed: (_busy || _mass == null)
                      ? null
                      : () => unawaited(_save(app)),
                  child: Text(_busy ? 'Сохранение…' : 'Сохранить'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Диалог «Погрешность веса» (администратор). Значение берётся из ваших
/// измерений, например из разброса показаний пустого лотка.
Future<void> showWeightErrorDialog(
  BuildContext context,
  CellSnapshot snapshot,
) async {
  final app = AppScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _WeightErrorDialog(app: app, snapshot: snapshot),
  );
  if (saved == true) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Погрешность веса сохранена')),
    );
  }
}

class _WeightErrorDialog extends StatefulWidget {
  const _WeightErrorDialog({required this.app, required this.snapshot});

  final AppController app;
  final CellSnapshot snapshot;

  @override
  State<_WeightErrorDialog> createState() => _WeightErrorDialogState();
}

class _WeightErrorDialogState extends State<_WeightErrorDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.snapshot.cell.weightErrorG > 0
        ? formatNumber(widget.snapshot.cell.weightErrorG, digits: 2)
        : '',
  );
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Пустое поле означает 0 («не задана»).
  double? get _value {
    final text = _controller.text.trim();
    if (text.isEmpty) return 0;
    return parseDecimal(text);
  }

  Future<void> _submit() async {
    final value = _value;
    if (value == null || value < 0) {
      setState(() => _error = 'Введите число в граммах, например 0,3');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final app = widget.app;
    final cell = widget.snapshot.cell;
    try {
      await app.data.run(
        () => app.data.source.updateCell(
          cell.copyWith(weightErrorG: value),
          actor: app.role ?? Role.employee,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = userMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cell = widget.snapshot.cell;
    final value = _value;
    final uncertainty = value == null
        ? 0
        : countUncertainty(weightErrorG: value, unitMassG: cell.unitMassG);
    final preview = uncertainty > 0
        ? 'Погрешность количества: ±$uncertainty ${cell.unit}'
        : 'Погрешность количества показываться не будет';
    final error = _error;
    return AlertDialog(
      title: Text('Погрешность веса: ${cell.name}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Введите погрешность веса ячейки по вашим измерениям, например '
              'разброс показаний пустого лотка. Пустое поле — не задана.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _controller,
              enabled: !_busy,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() => _error = null),
              decoration: const InputDecoration(
                labelText: 'Погрешность веса, г',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              preview,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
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
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _busy ? null : () => unawaited(_submit()),
          child: const Text('Сохранить'),
        ),
      ],
    );
  }
}
