import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/data/demo_data_source.dart';
import 'package:modustock/models/cell_snapshot.dart';
import 'package:modustock/models/stock_status.dart';
import 'package:modustock/state/filter_controller.dart';
import 'package:modustock/utils/stock_filters.dart';

void main() {
  final now = DateTime.utc(2026, 12, 4, 12);

  Future<List<CellSnapshot>> demoSnapshots() async {
    final source = DemoDataSource(clock: () => now, autoTick: false);
    final readings = await source.fetchReadings();
    source.dispose();
    return [
      for (final r in readings) CellSnapshot.from(r.cell, r.measurement, now),
    ];
  }

  List<String> names(List<CellSnapshot> items) =>
      [for (final item in items) item.cell.name];

  group('filterAndSortSnapshots', () {
    test('по статусу: Пусто, Мало, Нет связи, затем Норма по названию',
        () async {
      final result = filterAndSortSnapshots(await demoSnapshots());
      expect(names(result), [
        'Шайбы М5',
        'Резисторы',
        'Светодиоды 5 мм',
        'Болты М5',
        'Винты М3',
        'Гайки М4',
      ]);
    });

    test('по названию', () async {
      final result = filterAndSortSnapshots(
        await demoSnapshots(),
        sort: StockSort.name,
      );
      expect(names(result), [
        'Болты М5',
        'Винты М3',
        'Гайки М4',
        'Резисторы',
        'Светодиоды 5 мм',
        'Шайбы М5',
      ]);
    });

    test('по количеству: сначала где меньше всего', () async {
      final result = filterAndSortSnapshots(
        await demoSnapshots(),
        sort: StockSort.count,
      );
      expect(names(result), [
        'Шайбы М5',
        'Болты М5',
        'Резисторы',
        'Гайки М4',
        'Винты М3',
        'Светодиоды 5 мм',
      ]);
    });

    test('поиск по названию, материалу и месту без учёта регистра', () async {
      final items = await demoSnapshots();
      expect(
        names(filterAndSortSnapshots(items, query: 'ГАЙКИ')),
        ['Гайки М4'],
      );
      expect(
        names(filterAndSortSnapshots(items, query: 'электроники')),
        ['Резисторы', 'Светодиоды 5 мм'],
      );
      expect(filterAndSortSnapshots(items, query: 'нет такого'), isEmpty);
    });

    test('фильтр по статусу и сочетание с поиском', () async {
      final items = await demoSnapshots();
      expect(
        names(filterAndSortSnapshots(items, status: StockStatus.low)),
        ['Резисторы'],
      );
      expect(
        filterAndSortSnapshots(
          items,
          status: StockStatus.low,
          query: 'гайки',
        ),
        isEmpty,
      );
    });
  });

  test('summarizeSnapshots считает ячейки по статусам', () async {
    final summary = summarizeSnapshots(await demoSnapshots());
    expect(summary.total, 6);
    expect(summary.low, 1);
    expect(summary.empty, 1);
    expect(summary.offline, 1);
  });

  group('FilterController', () {
    test('уведомляет только при изменении значения', () {
      final controller = FilterController();
      var notified = 0;
      controller.addListener(() => notified += 1);
      controller.setQuery('гайки');
      controller.setQuery('гайки');
      controller.setStatus(StockStatus.low);
      controller.setSort(StockSort.name);
      expect(notified, 3);
      expect(controller.query, 'гайки');
      expect(controller.sort, StockSort.name);
    });

    test('clearStockFilters сбрасывает поиск и статус, но не сортировку', () {
      final controller = FilterController()
        ..setQuery('x')
        ..setStatus(StockStatus.empty)
        ..setSort(StockSort.count);
      controller.clearStockFilters();
      expect(controller.query, '');
      expect(controller.status, isNull);
      expect(controller.sort, StockSort.count);
    });

    test('фильтры истории и окно периода', () {
      final controller = FilterController()
        ..setHistoryCell('CELL-001')
        ..setHistoryPeriod(HistoryPeriod.week);
      expect(controller.historyPeriod.window, const Duration(days: 7));
      expect(HistoryPeriod.day.window, const Duration(hours: 24));
      expect(HistoryPeriod.all.window, isNull);
      controller.clearHistoryFilters();
      expect(controller.historyCellId, isNull);
      expect(controller.historyPeriod, HistoryPeriod.all);
    });
  });
}
