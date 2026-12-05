import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/data/data_exceptions.dart';
import 'package:modustock/data/data_source.dart';
import 'package:modustock/data/demo_data_source.dart';
import 'package:modustock/data/unavailable_data_source.dart';
import 'package:modustock/models/role.dart';
import 'package:modustock/models/stock_status.dart';
import 'package:modustock/state/data_controller.dart';

/// Демо-источник, который можно заставить «потерять сеть».
class _FlakySource extends DemoDataSource {
  _FlakySource(DateTime Function() clock)
      : super(clock: clock, autoTick: false);

  bool fail = false;

  @override
  Future<List<CellReading>> fetchReadings() {
    if (fail) throw const NetworkException();
    return super.fetchReadings();
  }
}

void main() {
  final now = DateTime.utc(2026, 12, 4, 12);

  test('до первой загрузки состояние loading', () {
    final controller = DataController(
      source: _FlakySource(() => now),
      clock: () => now,
    );
    expect(controller.state, DataLoadState.loading);
    expect(controller.snapshots(), isEmpty);
    controller.dispose();
  });

  test('refresh загружает ячейки и считает статусы', () async {
    final controller = DataController(
      source: _FlakySource(() => now),
      clock: () => now,
    );
    var notified = 0;
    controller.addListener(() => notified += 1);
    await controller.refresh();
    final snapshots = controller.snapshots();
    expect(controller.state, DataLoadState.ready);
    expect(controller.isOffline, isFalse);
    expect(controller.lastUpdatedAt, now);
    expect(snapshots, hasLength(6));
    expect(
      snapshots.where((s) => s.status == StockStatus.offline),
      hasLength(1),
    );
    expect(notified, 1);
    controller.dispose();
  });

  test('сбой после загрузки: данные остаются, включается офлайн', () async {
    final source = _FlakySource(() => now);
    final controller = DataController(source: source, clock: () => now);
    await controller.refresh();
    source.fail = true;
    await controller.refresh();
    expect(controller.state, DataLoadState.ready);
    expect(controller.isOffline, isTrue);
    expect(controller.snapshots(), hasLength(6));
    expect(controller.errorMessage, 'Нет связи с сервером');
    source.fail = false;
    await controller.refresh();
    expect(controller.isOffline, isFalse);
    expect(controller.errorMessage, isNull);
    controller.dispose();
  });

  test('сбой при первой загрузке даёт состояние error и retry', () async {
    final source = _FlakySource(() => now)..fail = true;
    final controller = DataController(source: source, clock: () => now);
    await controller.refresh();
    expect(controller.state, DataLoadState.error);
    expect(controller.snapshots(), isEmpty);
    expect(controller.errorMessage, isNotNull);
    source.fail = false;
    await controller.retry();
    expect(controller.state, DataLoadState.ready);
    expect(controller.snapshots(), hasLength(6));
    controller.dispose();
  });

  test('run выполняет действие и обновляет отметки заказа', () async {
    final source = _FlakySource(() => now);
    final controller = DataController(source: source, clock: () => now);
    await controller.refresh();
    expect(controller.orderMarkFor('CELL-002'), isNull);
    await controller.run(
      () => source.setOrdered(
        'CELL-002',
        ordered: true,
        actor: Role.purchaser,
      ),
    );
    expect(controller.orderMarkFor('CELL-002')?.orderedBy, Role.purchaser);
    controller.dispose();
  });

  test('источник без настройки даёт error с понятным текстом', () async {
    final controller = DataController(
      source: const UnavailableDataSource('Укажите адрес сервера'),
      clock: () => now,
    );
    await controller.refresh();
    expect(controller.state, DataLoadState.error);
    expect(controller.errorMessage, 'Укажите адрес сервера');
    controller.dispose();
  });
}
