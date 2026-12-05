import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/data_exceptions.dart';
import '../models/cell_snapshot.dart';
import '../state/app_scope.dart';
import '../theme/app_tokens.dart';
import '../utils/error_message.dart';
import '../utils/format.dart';

/// Описание поля ввода в диалоге.
class _FieldSpec {
  const _FieldSpec({
    required this.label,
    this.initial = '',
    this.numeric = false,
    this.decimal = false,
    this.multiline = false,
  });

  final String label;
  final String initial;

  /// Целое неотрицательное число: только цифры.
  final bool numeric;

  /// Дробное число: запятая или точка.
  final bool decimal;
  final bool multiline;
}

typedef _SubmitCallback = Future<void> Function(
  int choice,
  List<String> values,
);

/// Общий диалог с полями, необязательным переключателем и ошибкой
/// под полями. Ошибки проверки и источника данных показываются внутри.
class _FormDialog extends StatefulWidget {
  const _FormDialog({
    required this.title,
    required this.submitLabel,
    required this.fields,
    required this.onSubmit,
    this.intro,
    this.choices,
  });

  final String title;
  final String submitLabel;
  final List<_FieldSpec> fields;
  final _SubmitCallback onSubmit;
  final String? intro;
  final List<String>? choices;

  @override
  State<_FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<_FormDialog> {
  late final List<TextEditingController> _controllers = [
    for (final field in widget.fields)
      TextEditingController(text: field.initial),
  ];
  int _choice = 0;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_choice, [for (final c in _controllers) c.text]);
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

  TextInputType _keyboard(_FieldSpec field) {
    if (field.numeric) return TextInputType.number;
    if (field.decimal) {
      return const TextInputType.numberWithOptions(decimal: true);
    }
    if (field.multiline) return TextInputType.multiline;
    return TextInputType.text;
  }

  Widget _buildField(_FieldSpec field, TextEditingController controller) {
    return TextField(
      controller: controller,
      enabled: !_busy,
      keyboardType: _keyboard(field),
      inputFormatters:
          field.numeric ? [FilteringTextInputFormatter.digitsOnly] : null,
      minLines: field.multiline ? 2 : 1,
      maxLines: field.multiline ? 4 : 1,
      decoration: InputDecoration(labelText: field.label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final intro = widget.intro;
    final choices = widget.choices;
    final error = _error;
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (intro != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Text(intro, style: theme.textTheme.bodyMedium),
              ),
            if (choices != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: SegmentedButton<int>(
                  segments: [
                    for (var i = 0; i < choices.length; i++)
                      ButtonSegment<int>(value: i, label: Text(choices[i])),
                  ],
                  selected: {_choice},
                  onSelectionChanged: (value) =>
                      setState(() => _choice = value.first),
                ),
              ),
            for (var i = 0; i < widget.fields.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _buildField(widget.fields[i], _controllers[i]),
              ),
            if (error != null)
              Row(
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
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(widget.submitLabel),
        ),
      ],
    );
  }
}

Future<void> _showForm(
  BuildContext context, {
  required _FormDialog dialog,
  required String success,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => dialog,
  );
  if (saved == true) {
    messenger.showSnackBar(SnackBar(content: Text(success)));
  }
}

/// Ручная отметка «взял / положил». Комментарий обязателен.
Future<void> showManualMarkDialog(
  BuildContext context,
  CellSnapshot snapshot,
) {
  final app = AppScope.of(context);
  final cell = snapshot.cell;
  return _showForm(
    context,
    success: 'Отметка сохранена. Количество подтвердит следующее взвешивание',
    dialog: _FormDialog(
      title: 'Взял / положил: ${cell.name}',
      intro: 'Отметка не меняет количество. Его подтвердит следующее '
          'стабильное взвешивание.',
      submitLabel: 'Сохранить',
      choices: const ['Взял', 'Положил'],
      fields: [
        _FieldSpec(label: 'Количество, ${cell.unit}', numeric: true),
        const _FieldSpec(label: 'Комментарий (обязательно)', multiline: true),
      ],
      onSubmit: (choice, values) async {
        final quantity = int.tryParse(values[0].trim());
        if (quantity == null || quantity <= 0) {
          throw const ValidationException('Укажите количество больше нуля');
        }
        await app.markManual(
          cellId: cell.id,
          delta: choice == 0 ? -quantity : quantity,
          comment: values[1],
        );
      },
    ),
  );
}

/// Коррекция остатка администратором. Комментарий обязателен.
Future<void> showCorrectionDialog(
  BuildContext context,
  CellSnapshot snapshot,
) {
  final app = AppScope.of(context);
  final cell = snapshot.cell;
  return _showForm(
    context,
    success: 'Коррекция сохранена',
    dialog: _FormDialog(
      title: 'Коррекция: ${cell.name}',
      intro: 'Коррекция записывается в историю с комментарием. В демо-режиме '
          'вес пересчитается, на сервере будет записано событие.',
      submitLabel: 'Сохранить',
      fields: [
        _FieldSpec(
          label: 'Новое количество, ${cell.unit}',
          numeric: true,
          initial: '${snapshot.count}',
        ),
        const _FieldSpec(label: 'Комментарий (обязательно)', multiline: true),
      ],
      onSubmit: (choice, values) async {
        final count = int.tryParse(values[0].trim());
        if (count == null) {
          throw const ValidationException('Укажите количество целым числом');
        }
        await app.correctStock(
          cellId: cell.id,
          newCount: count,
          comment: values[1],
        );
      },
    ),
  );
}

/// Простая форма калибровки: тара и масса одной детали.
Future<void> showCalibrationDialog(
  BuildContext context,
  CellSnapshot snapshot,
) {
  final app = AppScope.of(context);
  final cell = snapshot.cell;
  return _showForm(
    context,
    success: 'Калибровка сохранена',
    dialog: _FormDialog(
      title: 'Калибровка: ${cell.name}',
      intro: 'Введите массу пустого лотка и массу одной детали. Количество '
          'пересчитается по текущему весу.',
      submitLabel: 'Сохранить',
      fields: [
        _FieldSpec(
          label: 'Масса пустого лотка (тара), г',
          decimal: true,
          initial: formatNumber(cell.tareG),
        ),
        _FieldSpec(
          label: 'Масса одной детали, г',
          decimal: true,
          initial: formatNumber(cell.unitMassG, digits: 2),
        ),
      ],
      onSubmit: (choice, values) async {
        final tare = parseDecimal(values[0]);
        final unitMass = parseDecimal(values[1]);
        if (tare == null || unitMass == null) {
          throw const ValidationException(
            'Введите числа в граммах, например 2,5',
          );
        }
        await app.calibrate(
          cellId: cell.id,
          tareG: tare,
          unitMassG: unitMass,
        );
      },
    ),
  );
}

/// Изменение минимального запаса.
Future<void> showMinStockDialog(BuildContext context, CellSnapshot snapshot) {
  final app = AppScope.of(context);
  final cell = snapshot.cell;
  return _showForm(
    context,
    success: 'Минимальный запас сохранён',
    dialog: _FormDialog(
      title: 'Минимальный запас: ${cell.name}',
      submitLabel: 'Сохранить',
      fields: [
        _FieldSpec(
          label: 'Минимальный запас, ${cell.unit}',
          numeric: true,
          initial: '${cell.minStock}',
        ),
      ],
      onSubmit: (choice, values) async {
        final minStock = int.tryParse(values[0].trim());
        if (minStock == null) {
          throw const ValidationException('Укажите целое число');
        }
        await app.setMinStock(cell.id, minStock);
      },
    ),
  );
}
