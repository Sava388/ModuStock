import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import 'calibration_screen.dart';

class NewCellScreen extends StatefulWidget {
  const NewCellScreen({super.key});
  @override
  State<NewCellScreen> createState() => _NewCellScreenState();
}

class _NewCellScreenState extends State<NewCellScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _number = TextEditingController(text: 'CELL-F01');
  final _location = TextEditingController(text: 'Верстак №1');
  final _minimum = TextEditingController(text: '10');
  final _initial = TextEditingController(text: '0');
  String _category = 'Крепёж';
  String _unit = 'шт.';
  AccountingType _type = AccountingType.weight;

  @override
  void dispose() {
    _name.dispose(); _number.dispose(); _location.dispose(); _minimum.dispose(); _initial.dispose(); super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Новая ячейка')),
    body: SafeArea(child: Form(
      key: _formKey,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
        TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Название материала'), validator: (v) => v == null || v.trim().isEmpty ? 'Введите название' : null),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(initialValue: _category, decoration: const InputDecoration(labelText: 'Категория'), items: ['Крепёж', 'Сопла', 'Филамент', 'Перчатки', 'Другое'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _category = v ?? _category)),
        const SizedBox(height: 12),
        DropdownButtonFormField<AccountingType>(initialValue: _type, decoration: const InputDecoration(labelText: 'Тип учёта'), items: const [DropdownMenuItem(value: AccountingType.weight, child: Text('Весовой')), DropdownMenuItem(value: AccountingType.qr, child: Text('QR')), DropdownMenuItem(value: AccountingType.manual, child: Text('Ручной'))], onChanged: (v) => setState(() => _type = v ?? _type)),
        const SizedBox(height: 12),
        TextFormField(controller: _number, decoration: const InputDecoration(labelText: 'Номер ячейки'), validator: (v) => v == null || v.trim().isEmpty ? 'Введите номер' : null),
        const SizedBox(height: 12),
        TextFormField(controller: _location, decoration: const InputDecoration(labelText: 'Место расположения')),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextFormField(controller: _minimum, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Минимум'))),
          const SizedBox(width: 10),
          Expanded(child: TextFormField(controller: _initial, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Начальный остаток'))),
        ]),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(initialValue: _unit, decoration: const InputDecoration(labelText: 'Единица'), items: ['шт.', 'г', 'кг', 'мл', 'пар', 'м'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _unit = v ?? _unit)),
        const SizedBox(height: 20),
        OutlinedButton.icon(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Демо: QR-код CELL-F01 привязан'))), icon: const Icon(Icons.qr_code_scanner), label: const Text('Привязать QR-код')),
        const SizedBox(height: 10),
        FilledButton.icon(onPressed: _create, icon: const Icon(Icons.add), label: const Text('Создать ячейку')),
      ]),
    )),
  );

  void _create() {
    if (!_formKey.currentState!.validate()) return;
    final state = AppScope.of(context);
    final cell = StockCell(
      id: _number.text.trim(), name: _name.text.trim(), category: _category,
      location: _location.text.trim(), unit: _unit,
      current: double.tryParse(_initial.text.replaceAll(',', '.')) ?? 0,
      minimum: double.tryParse(_minimum.text.replaceAll(',', '.')) ?? 0,
      type: _type, updatedAt: DateTime.now(),
      tareWeight: _type == AccountingType.weight ? 0 : null,
      totalWeight: _type == AccountingType.weight ? 0 : null,
      unitWeight: _type == AccountingType.weight ? 1 : null,
    );
    state.addCell(cell);
    if (_type == AccountingType.weight) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => CalibrationScreen(cellId: cell.id)));
    } else {
      Navigator.pop(context);
    }
  }
}
