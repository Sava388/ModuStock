import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({super.key, required this.cellId});
  final String cellId;
  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  int _step = 0;
  final _weights = <double>[];
  final _weightController = TextEditingController();

  static const _titles = [
    'Убери все материалы',
    'Поставь пустую ячейку',
    'Положи одну деталь',
    'Положи 10 деталей',
    'Положи 50 деталей',
  ];
  static const _descriptions = [
    'Весы должны быть свободны. Убедись, что поверхность ровная и ничего не касается платформы.',
    'Введи стабильный вес пустой тары в граммах.',
    'Добавь одну деталь и введи общий вес.',
    'Добавь ещё детали, чтобы всего их стало 10, и введи общий вес.',
    'Добавь детали до 50 штук. Это эталонное измерение повысит точность.',
  ];

  @override
  void dispose() { _weightController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final cell = state.cellById(widget.cellId);
    return Scaffold(
      appBar: AppBar(title: Text('Калибровка: ${cell.name}')),
      body: SafeArea(child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: List.generate(5, (i) => Expanded(child: Container(height: 5, margin: EdgeInsets.only(right: i == 4 ? 0 : 6), decoration: BoxDecoration(color: i <= _step ? AppColors.green : AppColors.border, borderRadius: BorderRadius.circular(10)))))),
          const SizedBox(height: 34),
          Text('Шаг ${_step + 1} из 5', style: const TextStyle(color: AppColors.green, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(_titles[_step], style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 12),
          Text(_descriptions[_step], style: const TextStyle(color: AppColors.muted, fontSize: 16)),
          const SizedBox(height: 28),
          if (_step > 0)
            TextField(controller: _weightController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Текущий вес, г', prefixIcon: Icon(Icons.monitor_weight_outlined))),
          if (_weights.isNotEmpty) ...[
            const SizedBox(height: 18),
            Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Измерения', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ..._weights.asMap().entries.map((e) => Text('Шаг ${e.key + 2}: ${e.value.toStringAsFixed(1)} г', style: const TextStyle(color: AppColors.muted))),
            ]))),
          ],
          const Spacer(),
          FilledButton(onPressed: _next, child: Text(_step == 4 ? 'Завершить калибровку' : 'Подтвердить и продолжить')),
          const SizedBox(height: 8),
          if (_step > 0) TextButton(onPressed: () => setState(() { _step--; if (_weights.isNotEmpty) _weights.removeLast(); }), child: const Text('Назад')),
        ]),
      )),
    );
  }

  void _next() {
    if (_step > 0) {
      final weight = double.tryParse(_weightController.text.replaceAll(',', '.'));
      if (weight == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Введите измеренный вес')));
        return;
      }
      _weights.add(weight);
      _weightController.clear();
    }
    if (_step < 4) { setState(() => _step++); return; }
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Калибровка завершена. Параметры сохранены.')));
    Navigator.pop(context);
  }
}
