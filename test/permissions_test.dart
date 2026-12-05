import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/data/authorized_data_source.dart';
import 'package:modustock/data/data_exceptions.dart';
import 'package:modustock/data/demo_data_source.dart';
import 'package:modustock/models/cell.dart';
import 'package:modustock/models/permissions.dart';
import 'package:modustock/models/role.dart';

void main() {
  group('Permissions', () {
    test('сотрудник: только просмотр и ручные отметки', () {
      final p = Permissions.forRole(Role.employee);
      expect(p.canMarkManual, isTrue);
      expect(p.canViewPurchase, isFalse);
      expect(p.canMarkOrdered, isFalse);
      expect(p.canEditMinStock, isFalse);
      expect(p.canExport, isFalse);
      expect(p.canCalibrate, isFalse);
      expect(p.canCorrectStock, isFalse);
      expect(p.canEditCells, isFalse);
      expect(p.canEditServerSettings, isFalse);
      expect(p.canManageUsers, isFalse);
    });

    test('закупщик: закупка, минимальный запас, экспорт', () {
      final p = Permissions.forRole(Role.purchaser);
      expect(p.canMarkManual, isTrue);
      expect(p.canViewPurchase, isTrue);
      expect(p.canMarkOrdered, isTrue);
      expect(p.canEditMinStock, isTrue);
      expect(p.canExport, isTrue);
      expect(p.canCalibrate, isFalse);
      expect(p.canCorrectStock, isFalse);
      expect(p.canEditCells, isFalse);
    });

    test('администратор: все права', () {
      final p = Permissions.forRole(Role.admin);
      expect(p.canCalibrate, isTrue);
      expect(p.canCorrectStock, isTrue);
      expect(p.canEditCells, isTrue);
      expect(p.canEditServerSettings, isTrue);
      expect(p.canManageUsers, isTrue);
    });
  });

  group('AuthorizedDataSource', () {
    late DemoDataSource inner;
    late AuthorizedDataSource source;
    Role? current;

    const newCell = Cell(
      id: '',
      name: 'Тест',
      material: 'Тест',
      unit: 'шт.',
      minStock: 5,
      tareG: 10,
      unitMassG: 1,
    );

    setUp(() {
      current = Role.employee;
      inner = DemoDataSource(autoTick: false);
      source = AuthorizedDataSource(inner: inner, roleProvider: () => current);
    });

    tearDown(() => source.dispose());

    test('без роли недоступно даже чтение', () async {
      current = null;
      await expectLater(
        source.fetchReadings(),
        throwsA(isA<PermissionDeniedException>()),
      );
      await expectLater(
        source.addManualMark(
          cellId: 'CELL-003',
          delta: -1,
          comment: 'тест',
          actor: Role.admin,
        ),
        throwsA(isA<PermissionDeniedException>()),
      );
    });

    test('сотрудник читает данные и ставит ручную отметку', () async {
      final readings = await source.fetchReadings();
      expect(readings, hasLength(6));
      final event = await source.addManualMark(
        cellId: 'CELL-003',
        delta: -1,
        comment: 'тест',
        actor: Role.admin,
      );
      expect(event.actor, Role.employee);
    });

    test('сотрудник не может менять запас, калибровать и исправлять', () async {
      await expectLater(
        source.setMinStock('CELL-003', 5, actor: Role.admin),
        throwsA(isA<PermissionDeniedException>()),
      );
      await expectLater(
        source.calibrate(
          cellId: 'CELL-003',
          tareG: 30,
          unitMassG: 2,
          actor: Role.admin,
        ),
        throwsA(isA<PermissionDeniedException>()),
      );
      await expectLater(
        source.applyAdminCorrection(
          cellId: 'CELL-003',
          newCount: 10,
          comment: 'тест',
          actor: Role.admin,
        ),
        throwsA(isA<PermissionDeniedException>()),
      );
      await expectLater(
        source.setOrdered('CELL-002', ordered: true, actor: Role.admin),
        throwsA(isA<PermissionDeniedException>()),
      );
      await expectLater(
        source.createCell(newCell, actor: Role.admin),
        throwsA(isA<PermissionDeniedException>()),
      );
      await expectLater(
        source.deleteCell('CELL-003', actor: Role.admin),
        throwsA(isA<PermissionDeniedException>()),
      );
    });

    test('отказ в правах не доходит до внутреннего источника', () async {
      await expectLater(
        source.calibrate(
          cellId: 'CELL-004',
          tareG: 99,
          unitMassG: 9,
          actor: Role.admin,
        ),
        throwsA(isA<PermissionDeniedException>()),
      );
      final reading = await inner.fetchReading('CELL-004');
      expect(reading.cell.tareG, 30);
      expect(reading.cell.unitMassG, 3);
    });

    test('закупщик меняет запас и отмечает заказ, но не калибрует', () async {
      current = Role.purchaser;
      final cell = await source.setMinStock('CELL-003', 25, actor: Role.employee);
      expect(cell.minStock, 25);
      final mark = await source.setOrdered(
        'CELL-002',
        ordered: true,
        actor: Role.employee,
      );
      expect(mark?.orderedBy, Role.purchaser);
      await expectLater(
        source.calibrate(
          cellId: 'CELL-003',
          tareG: 30,
          unitMassG: 2,
          actor: Role.purchaser,
        ),
        throwsA(isA<PermissionDeniedException>()),
      );
      await expectLater(
        source.applyAdminCorrection(
          cellId: 'CELL-003',
          newCount: 10,
          comment: 'тест',
          actor: Role.purchaser,
        ),
        throwsA(isA<PermissionDeniedException>()),
      );
    });

    test('администратор калибрует и исправляет остаток', () async {
      current = Role.admin;
      final cell = await source.calibrate(
        cellId: 'CELL-004',
        tareG: 31,
        unitMassG: 2.5,
        actor: Role.employee,
      );
      expect(cell.unitMassG, 2.5);
      final event = await source.applyAdminCorrection(
        cellId: 'CELL-004',
        newCount: 20,
        comment: 'пересчёт',
        actor: Role.employee,
      );
      expect(event.actor, Role.admin);
      expect(event.countAfter, 20);
    });
  });
}
