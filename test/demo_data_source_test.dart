import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/data/data_exceptions.dart';
import 'package:modustock/data/demo_data_source.dart';
import 'package:modustock/models/cell.dart';
import 'package:modustock/models/cell_snapshot.dart';
import 'package:modustock/models/event.dart';
import 'package:modustock/models/role.dart';
import 'package:modustock/models/stock_status.dart';

void main() {
  late DateTime now;

  DemoDataSource build({bool confirm = true}) => DemoDataSource(
        clock: () => now,
        autoTick: false,
        confirmMarksOnTick: confirm,
        random: math.Random(1),
      );

  setUp(() {
    now = DateTime.utc(2026, 12, 4, 12);
  });

  Future<CellSnapshot> snapshotOf(DemoDataSource source, String id) async {
    final reading = await source.fetchReading(id);
    return CellSnapshot.from(reading.cell, reading.measurement, now);
  }

  group('начальные данные', () {
    test('шесть весовых ячеек с нужными статусами', () async {
      final source = build();
      final readings = await source.fetchReadings();
      expect(readings, hasLength(6));
      final byId = {
        for (final r in readings)
          r.cell.id: CellSnapshot.from(r.cell, r.measurement, now),
      };
      expect(byId['CELL-001']!.status, StockStatus.normal);
      expect(byId['CELL-003']!.status, StockStatus.normal);
      expect(byId['CELL-004']!.status, StockStatus.normal);
      expect(byId['CELL-002']!.status, StockStatus.low);
      expect(byId['CELL-005']!.status, StockStatus.empty);
      expect(byId['CELL-006']!.status, StockStatus.offline);
      expect(byId['CELL-001']!.count, 120);
      expect(byId['CELL-003']!.count, 96);
      expect(byId['CELL-006']!.hasAccuracyWarning, isTrue);
      source.dispose();
    });

    test('история измерений для графика упорядочена по времени', () async {
      final source = build();
      final history = await source.fetchMeasurementHistory('CELL-001');
      expect(history, hasLength(24));
      expect(history.first.timestamp.isBefore(history.last.timestamp), isTrue);
      final recent = await source.fetchMeasurementHistory(
        'CELL-001',
        since: now.subtract(const Duration(minutes: 30)),
      );
      expect(recent.length, lessThan(24));
      source.dispose();
    });
  });

  group('имитация измерений', () {
    test('tick обновляет измерения всех ячеек, кроме «нет связи»', () async {
      final source = build();
      now = now.add(const Duration(seconds: 10));
      source.tick();
      final readings = await source.fetchReadings();
      for (final r in readings) {
        if (r.cell.id == 'CELL-006') {
          expect(r.measurement!.timestamp.isBefore(now), isTrue);
        } else {
          expect(r.measurement!.timestamp, now);
          final status = CellSnapshot.from(r.cell, r.measurement, now).status;
          expect(status, isNot(StockStatus.offline));
        }
      }
      expect((await snapshotOf(source, 'CELL-006')).status, StockStatus.offline);
      source.dispose();
    });

    test('пустая ячейка остаётся пустой', () async {
      final source = build();
      for (var i = 0; i < 20; i++) {
        now = now.add(const Duration(seconds: 10));
        source.tick();
      }
      expect((await snapshotOf(source, 'CELL-005')).count, 0);
      source.dispose();
    });

    test('количество определяется массой', () async {
      final source = build();
      source.recordWeight('CELL-003', 34 + 50 * 1.8);
      expect((await snapshotOf(source, 'CELL-003')).count, 50);
      source.dispose();
    });

    test('автоматическое изменение пишет событие датчика', () async {
      final source = build();
      source.recordWeight('CELL-003', 34 + 90 * 1.8);
      final events = await source.fetchEvents(cellId: 'CELL-003');
      expect(events.first.type, EventType.autoChange);
      expect(events.first.delta, -6);
      expect(events.first.actor, isNull);
      source.dispose();
    });
  });

  group('ручные отметки', () {
    test('нужен комментарий и ненулевое количество', () async {
      final source = build();
      expect(
        source.addManualMark(
          cellId: 'CELL-003',
          delta: -5,
          comment: '   ',
          actor: Role.employee,
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(
        source.addManualMark(
          cellId: 'CELL-003',
          delta: 0,
          comment: 'ок',
          actor: Role.employee,
        ),
        throwsA(isA<ValidationException>()),
      );
      source.dispose();
    });

    test('отметка не меняет массу и ожидает подтверждения', () async {
      final source = build();
      final event = await source.addManualMark(
        cellId: 'CELL-003',
        delta: -5,
        comment: 'Взял на занятие',
        actor: Role.employee,
      );
      expect(event.confirmation, ConfirmationStatus.pending);
      expect(event.type, EventType.manualMark);
      expect((await snapshotOf(source, 'CELL-003')).count, 96);
      source.dispose();
    });

    test('следующее измерение подтверждает отметку', () async {
      final source = build();
      final event = await source.addManualMark(
        cellId: 'CELL-003',
        delta: -5,
        comment: 'Взял на занятие',
        actor: Role.employee,
      );
      now = now.add(const Duration(seconds: 10));
      source.tick();
      final events = await source.fetchEvents(cellId: 'CELL-003');
      final updated = events.firstWhere((e) => e.id == event.id);
      expect(updated.confirmation, ConfirmationStatus.confirmed);
      expect((await snapshotOf(source, 'CELL-003')).count, 91);
      source.dispose();
    });

    test('совпавшее изменение массы даёт «подтверждено»', () async {
      final source = build(confirm: false);
      final event = await source.addManualMark(
        cellId: 'CELL-003',
        delta: -5,
        comment: 'Взял',
        actor: Role.employee,
      );
      source.recordWeight('CELL-003', 34 + 91 * 1.8);
      final events = await source.fetchEvents(cellId: 'CELL-003');
      final updated = events.firstWhere((e) => e.id == event.id);
      expect(updated.confirmation, ConfirmationStatus.confirmed);
      source.dispose();
    });

    test('несовпавшее изменение массы даёт «расхождение»', () async {
      final source = build(confirm: false);
      final event = await source.addManualMark(
        cellId: 'CELL-003',
        delta: -5,
        comment: 'Взял',
        actor: Role.employee,
      );
      source.recordWeight('CELL-003', 34 + 96 * 1.8);
      final events = await source.fetchEvents(cellId: 'CELL-003');
      final updated = events.firstWhere((e) => e.id == event.id);
      expect(updated.confirmation, ConfirmationStatus.mismatch);
      source.dispose();
    });

    test('нестабильное измерение не подтверждает отметку', () async {
      final source = build(confirm: false);
      final event = await source.addManualMark(
        cellId: 'CELL-003',
        delta: -5,
        comment: 'Взял',
        actor: Role.employee,
      );
      source.recordWeight('CELL-003', 34 + 91 * 1.8, stable: false);
      final events = await source.fetchEvents(cellId: 'CELL-003');
      final updated = events.firstWhere((e) => e.id == event.id);
      expect(updated.confirmation, ConfirmationStatus.pending);
      source.dispose();
    });
  });

  group('коррекция и калибровка', () {
    test('коррекция меняет массу так, чтобы получилось нужное количество',
        () async {
      final source = build();
      final event = await source.applyAdminCorrection(
        cellId: 'CELL-004',
        newCount: 60,
        comment: 'Пересчитал вручную',
        actor: Role.admin,
      );
      expect(event.type, EventType.adminCorrection);
      expect(event.delta, 18);
      expect(event.actor, Role.admin);
      expect((await snapshotOf(source, 'CELL-004')).count, 60);
      source.dispose();
    });

    test('коррекция требует комментарий', () async {
      final source = build();
      expect(
        source.applyAdminCorrection(
          cellId: 'CELL-004',
          newCount: 60,
          comment: '',
          actor: Role.admin,
        ),
        throwsA(isA<ValidationException>()),
      );
      source.dispose();
    });

    test('калибровка проверяет значения и пишет событие', () async {
      final source = build();
      expect(
        source.calibrate(
          cellId: 'CELL-004',
          tareG: 30,
          unitMassG: 0,
          actor: Role.admin,
        ),
        throwsA(isA<ValidationException>()),
      );
      final cell = await source.calibrate(
        cellId: 'CELL-004',
        tareG: 30,
        unitMassG: 2,
        actor: Role.admin,
      );
      expect(cell.unitMassG, 2);
      final events = await source.fetchEvents(cellId: 'CELL-004');
      expect(events.first.type, EventType.calibration);
      source.dispose();
    });

    test('минимальный запас: отрицательное значение и неизвестная ячейка',
        () async {
      final source = build();
      expect(
        source.setMinStock('CELL-004', -1, actor: Role.purchaser),
        throwsA(isA<ValidationException>()),
      );
      expect(
        source.setMinStock('NO-SUCH', 5, actor: Role.purchaser),
        throwsA(isA<NotFoundException>()),
      );
      final cell = await source.setMinStock('CELL-004', 25, actor: Role.admin);
      expect(cell.minStock, 25);
      source.dispose();
    });
  });

  group('управление ячейками и закупка', () {
    test('создание и удаление ячейки', () async {
      final source = build();
      final created = await source.createCell(
        const Cell(
          id: '',
          name: 'Стойки',
          material: 'Стойки М3',
          unit: 'шт.',
          minStock: 10,
          tareG: 20,
          unitMassG: 4,
        ),
        actor: Role.admin,
      );
      expect(created.id, 'CELL-007');
      expect((await snapshotOf(source, created.id)).status, StockStatus.empty);
      await source.deleteCell(created.id, actor: Role.admin);
      expect(
        source.fetchReading(created.id),
        throwsA(isA<NotFoundException>()),
      );
      source.dispose();
    });

    test('создание проверяет данные', () async {
      final source = build();
      expect(
        source.createCell(
          const Cell(
            id: '',
            name: ' ',
            material: 'x',
            unit: 'шт.',
            minStock: 1,
            tareG: 1,
            unitMassG: 1,
          ),
          actor: Role.admin,
        ),
        throwsA(isA<ValidationException>()),
      );
      source.dispose();
    });

    test('отметка «заказано» ставится и снимается', () async {
      final source = build();
      final mark = await source.setOrdered(
        'CELL-002',
        ordered: true,
        actor: Role.purchaser,
      );
      expect(mark!.orderedBy, Role.purchaser);
      expect(await source.fetchOrderMarks(), hasLength(1));
      final cleared = await source.setOrdered(
        'CELL-002',
        ordered: false,
        actor: Role.purchaser,
      );
      expect(cleared, isNull);
      expect(await source.fetchOrderMarks(), isEmpty);
      source.dispose();
    });
  });

  group('история событий', () {
    test('события отсортированы и фильтруются по периоду', () async {
      final source = build();
      final all = await source.fetchEvents();
      for (var i = 1; i < all.length; i++) {
        expect(
          all[i - 1].timestamp.isBefore(all[i].timestamp),
          isFalse,
        );
      }
      final recent = await source.fetchEvents(
        from: now.subtract(const Duration(hours: 1)),
      );
      expect(recent, hasLength(1));
      expect(recent.single.cellId, 'CELL-002');
      source.dispose();
    });
  });
}
