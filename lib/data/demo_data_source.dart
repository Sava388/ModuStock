import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../models/cell.dart';
import '../models/event.dart';
import '../models/measurement.dart';
import '../models/order_mark.dart';
import '../models/role.dart';
import '../utils/calculations.dart';
import '../utils/clock.dart';
import '../utils/id_generator.dart';
import 'data_exceptions.dart';
import 'data_source.dart';
import 'validators.dart';

/// Состояние демо-ячейки: масса лотка и признак «нет связи».
class _DemoCell {
  _DemoCell({required this.cell, required this.weightG, this.offline = false});

  Cell cell;
  double weightG;
  bool offline;
}

/// Ручная отметка, ожидающая подтверждения массой.
class _PendingMark {
  const _PendingMark({
    required this.eventId,
    required this.cellId,
    required this.delta,
    required this.countBefore,
  });

  final String eventId;
  final String cellId;
  final int delta;
  final int countBefore;
}

/// Демо-источник данных: все значения условные и демонстрационные.
///
/// Источником истины является масса лотка. Количество вычисляется из неё
/// функцией calculateCount. Раз в [tickInterval] приходит новое измерение по
/// каждой ячейке, кроме той, что помечена как «нет связи». Для тестов есть
/// метод [tick], а время передаётся через [clock].
class DemoDataSource implements DataSource {
  DemoDataSource({
    Clock? clock,
    Duration tickInterval = const Duration(seconds: 10),
    bool autoTick = true,
    bool confirmMarksOnTick = true,
    Duration latency = Duration.zero,
    math.Random? random,
    IdGenerator? ids,
  })  : _clock = clock ?? DateTime.now,
        _confirmMarksOnTick = confirmMarksOnTick,
        _latency = latency,
        _random = random ?? math.Random(42),
        _ids = ids ?? IdGenerator() {
    _seed();
    if (autoTick) {
      _timer = Timer.periodic(tickInterval, (_) => tick());
    }
  }

  final Clock _clock;

  /// Если true, при следующем измерении демо «физически» применяет
  /// отмеченное изменение (так отметка становится «подтверждена»).
  final bool _confirmMarksOnTick;
  final Duration _latency;
  final math.Random _random;
  final IdGenerator _ids;

  final Map<String, _DemoCell> _cells = {};
  final Map<String, List<Measurement>> _history = {};
  final List<Event> _events = [];
  final Map<String, OrderMark> _orderMarks = {};
  final List<_PendingMark> _pending = [];
  Timer? _timer;
  int _nextCellNumber = 7;

  static const int _maxHistory = 200;

  /// Вероятность того, что за один тик из непустой ячейки возьмут 1–3 детали.
  static const double _takeChance = 0.10;

  /// Вероятность редкого пополнения непустой ячейки за один тик.
  static const double _restockChance = 0.01;

  // ---------------------------------------------------------------- чтение

  @override
  Future<List<CellReading>> fetchReadings() async {
    await _wait();
    return [for (final entry in _cells.values) _reading(entry)];
  }

  @override
  Future<CellReading> fetchReading(String cellId) async {
    await _wait();
    return _reading(_entry(cellId));
  }

  @override
  Future<List<Measurement>> fetchMeasurementHistory(
    String cellId, {
    DateTime? since,
    int limit = 200,
  }) async {
    await _wait();
    _entry(cellId);
    final all = _history[cellId] ?? const <Measurement>[];
    final filtered = since == null
        ? all
        : all.where((m) => !m.timestamp.isBefore(since)).toList();
    return filtered.length > limit
        ? filtered.sublist(filtered.length - limit)
        : List<Measurement>.of(filtered);
  }

  @override
  Future<List<Event>> fetchEvents({
    String? cellId,
    DateTime? from,
    DateTime? to,
    int limit = 200,
  }) async {
    await _wait();
    final result = _events.where((e) {
      if (cellId != null && e.cellId != cellId) return false;
      if (from != null && e.timestamp.isBefore(from)) return false;
      if (to != null && e.timestamp.isAfter(to)) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return result.length > limit ? result.sublist(0, limit) : result;
  }

  @override
  Future<List<OrderMark>> fetchOrderMarks() async {
    await _wait();
    return _orderMarks.values.toList();
  }

  // --------------------------------------------------------------- запись

  @override
  Future<Cell> createCell(Cell cell, {required Role actor}) async {
    await _wait();
    validateCell(cell);
    final id = 'CELL-${_nextCellNumber.toString().padLeft(3, '0')}';
    _nextCellNumber += 1;
    final created = cell.copyWith(id: id);
    final entry = _DemoCell(cell: created, weightG: created.tareG);
    _cells[id] = entry;
    _history[id] = [];
    _recordMeasurement(entry, created.tareG, _clock(),
        logChange: false, resolvePending: false);
    return created;
  }

  /// Меняет название, материал, единицы, минимальный запас и т. п.
  /// Тару и массу детали не меняет: для этого есть [calibrate].
  @override
  Future<Cell> updateCell(Cell cell, {required Role actor}) async {
    await _wait();
    final entry = _entry(cell.id);
    validateCell(cell);
    entry.cell = cell.copyWith(
      tareG: entry.cell.tareG,
      unitMassG: entry.cell.unitMassG,
    );
    return entry.cell;
  }

  @override
  Future<void> deleteCell(String cellId, {required Role actor}) async {
    await _wait();
    _entry(cellId);
    _cells.remove(cellId);
    _history.remove(cellId);
    _orderMarks.remove(cellId);
    _events.removeWhere((e) => e.cellId == cellId);
    _pending.removeWhere((p) => p.cellId == cellId);
  }

  @override
  Future<Cell> setMinStock(
    String cellId,
    int minStock, {
    required Role actor,
  }) async {
    await _wait();
    final entry = _entry(cellId);
    validateMinStock(minStock);
    entry.cell = entry.cell.copyWith(minStock: minStock);
    return entry.cell;
  }

  @override
  Future<Event> addManualMark({
    required String cellId,
    required int delta,
    required String comment,
    required Role actor,
  }) async {
    await _wait();
    final entry = _entry(cellId);
    if (delta == 0) {
      throw const ValidationException('Укажите количество деталей');
    }
    final text = requireComment(comment);
    final count = _countOf(entry);
    final event = _addEvent(
      cellId: cellId,
      type: EventType.manualMark,
      delta: delta,
      countAfter: count,
      actor: actor,
      comment: text,
      confirmation: ConfirmationStatus.pending,
    );
    _pending.add(_PendingMark(
      eventId: event.id,
      cellId: cellId,
      delta: delta,
      countBefore: count,
    ));
    return event;
  }

  /// В демо-режиме коррекция меняет массу так, чтобы количество стало
  /// равным [newCount]. На сервере массу вручную менять нельзя.
  @override
  Future<Event> applyAdminCorrection({
    required String cellId,
    required int newCount,
    required String comment,
    required Role actor,
  }) async {
    await _wait();
    final entry = _entry(cellId);
    if (newCount < 0) {
      throw const ValidationException('Количество не может быть отрицательным');
    }
    final text = requireComment(comment);
    final before = _countOf(entry);
    final cell = entry.cell;
    _recordMeasurement(
      entry,
      cell.tareG + newCount * cell.unitMassG,
      _clock(),
      logChange: false,
      resolvePending: false,
    );
    return _addEvent(
      cellId: cellId,
      type: EventType.adminCorrection,
      delta: newCount - before,
      countAfter: newCount,
      actor: actor,
      comment: text,
    );
  }

  @override
  Future<Cell> calibrate({
    required String cellId,
    required double tareG,
    required double unitMassG,
    required Role actor,
  }) async {
    await _wait();
    final entry = _entry(cellId);
    validateCalibration(tareG: tareG, unitMassG: unitMassG);
    final before = _countOf(entry);
    entry.cell = entry.cell.copyWith(tareG: tareG, unitMassG: unitMassG);
    final after = _countOf(entry);
    _addEvent(
      cellId: cellId,
      type: EventType.calibration,
      delta: after - before,
      countAfter: after,
      actor: actor,
      comment: 'Тара ${_fmt(tareG, 1)} г, '
          'масса детали ${_fmt(unitMassG, 2)} г',
    );
    return entry.cell;
  }

  @override
  Future<OrderMark?> setOrdered(
    String cellId, {
    required bool ordered,
    required Role actor,
  }) async {
    await _wait();
    _entry(cellId);
    if (!ordered) {
      _orderMarks.remove(cellId);
      return null;
    }
    final mark = OrderMark(
      cellId: cellId,
      orderedAt: _clock(),
      orderedBy: actor,
    );
    _orderMarks[cellId] = mark;
    return mark;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
  }

  // ------------------------------------------------------------ имитация

  /// Одно «измерение датчика» по всем ячейкам, кроме тех, что без связи.
  /// Меняется масса, а количество вычисляется из неё. Если [now] не задано,
  /// берётся время из [Clock].
  void tick([DateTime? now]) {
    final moment = now ?? _clock();
    for (final entry in _cells.values.toList()) {
      if (entry.offline) continue;
      final cell = entry.cell;
      final countBefore = _countOf(entry);
      final pending = _pending.where((p) => p.cellId == cell.id).toList();
      var target = countBefore;
      if (pending.isNotEmpty && _confirmMarksOnTick) {
        final sum = pending.fold<int>(0, (total, p) => total + p.delta);
        target = math.max(0, countBefore + sum);
      } else if (countBefore > 0) {
        final roll = _random.nextDouble();
        if (roll < _takeChance) {
          target = math.max(0, countBefore - (1 + _random.nextInt(3)));
        } else if (roll > 1 - _restockChance) {
          target = countBefore + 10 + _random.nextInt(21);
        }
      }
      // Шум не больше 10 % массы одной детали, чтобы счёт не «прыгал».
      final noise = target == 0
          ? 0.0
          : (_random.nextDouble() - 0.5) * 0.2 * cell.unitMassG;
      _recordMeasurement(
        entry,
        cell.tareG + target * cell.unitMassG + noise,
        moment,
      );
    }
  }

  /// Только для тестов: записывает измерение массы по ячейке.
  @visibleForTesting
  void recordWeight(String cellId, double weightG, {bool stable = true}) {
    _recordMeasurement(_entry(cellId), weightG, _clock(), stable: stable);
  }

  /// Только для тестов: включает или выключает «нет связи» для ячейки.
  @visibleForTesting
  void setOffline(String cellId, bool offline) {
    _entry(cellId).offline = offline;
  }

  // ------------------------------------------------------------ внутреннее

  /// Число с десятичной запятой, как принято в русском интерфейсе.
  static String _fmt(double value, int digits) =>
      value.toStringAsFixed(digits).replaceAll('.', ',');

  Future<void> _wait() => _latency == Duration.zero
      ? Future<void>.value()
      : Future<void>.delayed(_latency);

  _DemoCell _entry(String cellId) {
    final entry = _cells[cellId];
    if (entry == null) {
      throw const NotFoundException('Ячейка не найдена');
    }
    return entry;
  }

  int _countOf(_DemoCell entry) => calculateCount(
        weight: entry.weightG,
        tare: entry.cell.tareG,
        unitMass: entry.cell.unitMassG,
      );

  Measurement? _latest(String cellId) {
    final list = _history[cellId];
    return (list == null || list.isEmpty) ? null : list.last;
  }

  CellReading _reading(_DemoCell entry) =>
      CellReading(cell: entry.cell, measurement: _latest(entry.cell.id));

  Event _addEvent({
    required String cellId,
    required EventType type,
    required int delta,
    required int countAfter,
    Role? actor,
    String? comment,
    ConfirmationStatus confirmation = ConfirmationStatus.notApplicable,
    DateTime? at,
  }) {
    final event = Event(
      id: _ids.next(),
      cellId: cellId,
      type: type,
      timestamp: at ?? _clock(),
      delta: delta,
      countAfter: countAfter,
      actor: actor,
      comment: comment,
      confirmation: confirmation,
    );
    _events.add(event);
    return event;
  }

  void _recordMeasurement(
    _DemoCell entry,
    double weightG,
    DateTime now, {
    bool stable = true,
    bool logChange = true,
    bool resolvePending = true,
  }) {
    final before = _countOf(entry);
    entry.weightG = weightG;
    final after = _countOf(entry);
    final id = entry.cell.id;
    final history = _history.putIfAbsent(id, () => []);
    history.add(Measurement(
      cellId: id,
      weightG: weightG,
      timestamp: now,
      stable: stable,
    ));
    if (history.length > _maxHistory) {
      history.removeAt(0);
    }
    if (logChange && after != before) {
      _addEvent(
        cellId: id,
        type: EventType.autoChange,
        delta: after - before,
        countAfter: after,
        at: now,
      );
    }
    if (resolvePending && stable) {
      _resolvePending(id, after);
    }
  }

  /// Следующее стабильное измерение подтверждает отметки или фиксирует
  /// расхождение: сравнивается суммарное изменение количества.
  void _resolvePending(String cellId, int countAfter) {
    final marks = _pending.where((p) => p.cellId == cellId).toList();
    if (marks.isEmpty) return;
    final total = marks.fold<int>(0, (sum, p) => sum + p.delta);
    final status = resolveManualMark(
      markDelta: total,
      countBefore: marks.first.countBefore,
      countAfter: countAfter,
    );
    for (final mark in marks) {
      final index = _events.indexWhere((e) => e.id == mark.eventId);
      if (index >= 0) {
        _events[index] = _events[index].copyWith(confirmation: status);
      }
    }
    _pending.removeWhere((p) => p.cellId == cellId);
  }

  void _seed() {
    final now = _clock();
    // Все значения ниже условные и демонстрационные.
    _addDemoCell(
      now,
      const Cell(
        id: 'CELL-001',
        name: 'Винты М3',
        material: 'Винты М3×12',
        unit: 'шт.',
        minStock: 30,
        tareG: 40,
        unitMassG: 1.5,
        location: 'Верстак №1',
        iconKey: 'hardware',
      ),
      count: 120,
      startCount: 150,
    );
    _addDemoCell(
      now,
      const Cell(
        id: 'CELL-002',
        name: 'Резисторы',
        material: 'Резисторы 0,25 Вт',
        unit: 'шт.',
        minStock: 100,
        tareG: 25,
        unitMassG: 0.25,
        location: 'Ящик электроники',
        iconKey: 'memory',
      ),
      count: 85,
      startCount: 140,
    );
    _addDemoCell(
      now,
      const Cell(
        id: 'CELL-003',
        name: 'Гайки М4',
        material: 'Гайки М4',
        unit: 'шт.',
        minStock: 20,
        tareG: 34,
        unitMassG: 1.8,
        location: 'Верстак №2',
        iconKey: 'hardware',
      ),
      count: 96,
      startCount: 110,
    );
    _addDemoCell(
      now,
      const Cell(
        id: 'CELL-004',
        name: 'Болты М5',
        material: 'Болты М5×20',
        unit: 'шт.',
        minStock: 15,
        tareG: 30,
        unitMassG: 3,
        location: 'Верстак №2',
        iconKey: 'hardware',
      ),
      count: 42,
      startCount: 48,
    );
    _addDemoCell(
      now,
      const Cell(
        id: 'CELL-005',
        name: 'Шайбы М5',
        material: 'Шайбы М5',
        unit: 'шт.',
        minStock: 25,
        tareG: 28,
        unitMassG: 0.8,
        location: 'Верстак №1',
        iconKey: 'circle',
      ),
      count: 0,
      startCount: 20,
    );
    _addDemoCell(
      now,
      const Cell(
        id: 'CELL-006',
        name: 'Светодиоды 5 мм',
        material: 'Светодиоды 5 мм',
        unit: 'шт.',
        minStock: 50,
        tareG: 22,
        unitMassG: 0.3,
        location: 'Ящик электроники',
        iconKey: 'lightbulb',
      ),
      count: 140,
      startCount: 140,
      offline: true,
    );
    _events.addAll([
      Event(
        id: _ids.next(),
        cellId: 'CELL-002',
        type: EventType.autoChange,
        timestamp: now.subtract(const Duration(minutes: 40)),
        delta: -15,
        countAfter: 85,
      ),
      Event(
        id: _ids.next(),
        cellId: 'CELL-003',
        type: EventType.autoChange,
        timestamp: now.subtract(const Duration(hours: 2, minutes: 50)),
        delta: -8,
        countAfter: 96,
      ),
      Event(
        id: _ids.next(),
        cellId: 'CELL-003',
        type: EventType.manualMark,
        timestamp: now.subtract(const Duration(hours: 3)),
        delta: -8,
        countAfter: 104,
        actor: Role.employee,
        comment: 'Взял на занятие кружка',
        confirmation: ConfirmationStatus.confirmed,
      ),
      Event(
        id: _ids.next(),
        cellId: 'CELL-004',
        type: EventType.manualMark,
        timestamp: now.subtract(const Duration(hours: 5)),
        delta: 5,
        countAfter: 37,
        actor: Role.employee,
        comment: 'Положил после инвентаризации',
        confirmation: ConfirmationStatus.mismatch,
      ),
      Event(
        id: _ids.next(),
        cellId: 'CELL-005',
        type: EventType.adminCorrection,
        timestamp: now.subtract(const Duration(days: 1)),
        delta: -3,
        countAfter: 0,
        actor: Role.admin,
        comment: 'Остаток пересчитан вручную после уборки',
      ),
      Event(
        id: _ids.next(),
        cellId: 'CELL-001',
        type: EventType.calibration,
        timestamp: now.subtract(const Duration(days: 2)),
        delta: 0,
        countAfter: 120,
        actor: Role.admin,
        comment: 'Тара 40,0 г, масса детали 1,50 г (демонстрационные значения)',
      ),
    ]);
  }

  /// Добавляет демо-ячейку и историю из 24 измерений с шагом 5 минут.
  void _addDemoCell(
    DateTime now,
    Cell cell, {
    required int count,
    required int startCount,
    bool offline = false,
  }) {
    const points = 24;
    final lastAt = offline ? now.subtract(const Duration(minutes: 2)) : now;
    final history = <Measurement>[];
    for (var i = 0; i < points; i++) {
      final c = startCount + ((count - startCount) * i / (points - 1)).round();
      history.add(Measurement(
        cellId: cell.id,
        weightG: cell.tareG + c * cell.unitMassG,
        timestamp: lastAt.subtract(Duration(minutes: 5 * (points - 1 - i))),
      ));
    }
    _history[cell.id] = history;
    _cells[cell.id] = _DemoCell(
      cell: cell,
      weightG: history.last.weightG,
      offline: offline,
    );
  }
}
