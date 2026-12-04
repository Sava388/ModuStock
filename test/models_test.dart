import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/models/cell.dart';
import 'package:modustock/models/cell_snapshot.dart';
import 'package:modustock/models/event.dart';
import 'package:modustock/models/measurement.dart';
import 'package:modustock/models/role.dart';
import 'package:modustock/models/stock_status.dart';

void main() {
  final now = DateTime.utc(2026, 12, 4, 12);
  const cell = Cell(
    id: 'CELL-A01',
    name: 'Гайки М4',
    material: 'Гайки М4',
    unit: 'шт.',
    minStock: 20,
    tareG: 34,
    unitMassG: 1.8,
    location: 'Верстак №2',
  );

  group('Cell', () {
    test('toJson и fromJson сохраняют данные', () {
      expect(Cell.fromJson(cell.toJson()).toJson(), cell.toJson());
    });

    test('fromJson принимает целые числа', () {
      final parsed = Cell.fromJson({
        'id': 'c1',
        'name': 'n',
        'material': 'm',
        'unit': 'шт.',
        'min_stock': 20,
        'tare_g': 34,
        'unit_mass_g': 2,
      });
      expect(parsed.tareG, 34.0);
      expect(parsed.unitMassG, 2.0);
      expect(parsed.location, '');
    });

    test('copyWith меняет только указанные поля', () {
      final changed = cell.copyWith(minStock: 30);
      expect(changed.minStock, 30);
      expect(changed.name, cell.name);
    });
  });

  group('Measurement', () {
    test('toJson и fromJson сохраняют данные', () {
      final measurement = Measurement(
        cellId: 'CELL-A01',
        weightG: 206.8,
        timestamp: now,
        stable: false,
      );
      final parsed = Measurement.fromJson(measurement.toJson());
      expect(parsed.toJson(), measurement.toJson());
      expect(parsed.stable, isFalse);
    });

    test('по умолчанию измерение стабильное', () {
      final parsed = Measurement.fromJson({
        'cell_id': 'CELL-A01',
        'weight_g': 100,
        'timestamp': '2026-12-04T12:00:00Z',
      });
      expect(parsed.stable, isTrue);
      expect(parsed.weightG, 100.0);
    });
  });

  group('Event', () {
    test('ручная отметка проходит через JSON без потерь', () {
      final event = Event(
        id: 'EV-000001',
        cellId: 'CELL-A01',
        type: EventType.manualMark,
        timestamp: now,
        delta: -5,
        countAfter: 91,
        actor: Role.employee,
        comment: 'Взял на занятие',
        confirmation: ConfirmationStatus.pending,
      );
      final parsed = Event.fromJson(event.toJson());
      expect(parsed.toJson(), event.toJson());
      expect(parsed.actor, Role.employee);
      expect(parsed.confirmation, ConfirmationStatus.pending);
      expect(parsed.isTaken, isTrue);
    });

    test('событие датчика без актора и комментария', () {
      final event = Event(
        id: 'EV-000002',
        cellId: 'CELL-A01',
        type: EventType.autoChange,
        timestamp: now,
        delta: -2,
        countAfter: 94,
      );
      final parsed = Event.fromJson(event.toJson());
      expect(parsed.actor, isNull);
      expect(parsed.comment, isNull);
      expect(parsed.confirmation, ConfirmationStatus.notApplicable);
    });

    test('неизвестные значения перечислений заменяются безопасными', () {
      final parsed = Event.fromJson({
        'id': 'EV-000003',
        'cell_id': 'CELL-A01',
        'type': 'unknown_type',
        'timestamp': '2026-12-04T12:00:00Z',
        'delta': 1,
        'count_after': 10,
        'actor_role': 'unknown_role',
        'confirmation': 'unknown_status',
      });
      expect(parsed.type, EventType.autoChange);
      expect(parsed.actor, Role.employee);
      expect(parsed.confirmation, ConfirmationStatus.notApplicable);
    });
  });

  group('CellSnapshot', () {
    test('считает количество, статус и прогресс по измерению', () {
      final snapshot = CellSnapshot.from(
        cell,
        Measurement(cellId: 'CELL-A01', weightG: 206.8, timestamp: now),
        now,
      );
      expect(snapshot.count, 96);
      expect(snapshot.status, StockStatus.normal);
      expect(snapshot.progress, 1.0);
      expect(snapshot.hasAccuracyWarning, isFalse);
    });

    test('без измерений ячейка в статусе Нет связи', () {
      final snapshot = CellSnapshot.from(cell, null, now);
      expect(snapshot.status, StockStatus.offline);
      expect(snapshot.count, 0);
    });

    test('устаревшее измерение даёт Нет связи', () {
      final snapshot = CellSnapshot.from(
        cell,
        Measurement(
          cellId: 'CELL-A01',
          weightG: 206.8,
          timestamp: now.subtract(const Duration(seconds: 45)),
        ),
        now,
      );
      expect(snapshot.status, StockStatus.offline);
    });

    test('очень лёгкая деталь даёт предупреждение о точности', () {
      final light = cell.copyWith(unitMassG: 0.3);
      final snapshot = CellSnapshot.from(light, null, now);
      expect(snapshot.hasAccuracyWarning, isTrue);
    });
  });
}
