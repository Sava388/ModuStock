import 'package:flutter/foundation.dart';

import '../models/stock_status.dart';
import '../utils/stock_filters.dart';

/// Период фильтра истории.
enum HistoryPeriod { all, day, week }

extension HistoryPeriodWindow on HistoryPeriod {
  /// Длина окна от текущего момента; null означает «за всё время».
  Duration? get window => switch (this) {
        HistoryPeriod.all => null,
        HistoryPeriod.day => const Duration(hours: 24),
        HistoryPeriod.week => const Duration(days: 7),
      };
}

/// Поиск, фильтры и сортировка экранов «Остатки» и «История».
class FilterController extends ChangeNotifier {
  String _query = '';
  StockStatus? _status;
  StockSort _sort = StockSort.status;
  String? _historyCellId;
  HistoryPeriod _historyPeriod = HistoryPeriod.all;

  String get query => _query;
  StockStatus? get status => _status;
  StockSort get sort => _sort;
  String? get historyCellId => _historyCellId;
  HistoryPeriod get historyPeriod => _historyPeriod;

  void setQuery(String value) {
    if (value == _query) return;
    _query = value;
    notifyListeners();
  }

  void setStatus(StockStatus? value) {
    if (value == _status) return;
    _status = value;
    notifyListeners();
  }

  void setSort(StockSort value) {
    if (value == _sort) return;
    _sort = value;
    notifyListeners();
  }

  void setHistoryCell(String? value) {
    if (value == _historyCellId) return;
    _historyCellId = value;
    notifyListeners();
  }

  void setHistoryPeriod(HistoryPeriod value) {
    if (value == _historyPeriod) return;
    _historyPeriod = value;
    notifyListeners();
  }

  /// Сбрасывает поиск и фильтр по статусу (сортировка сохраняется).
  void clearStockFilters() {
    if (_query.isEmpty && _status == null) return;
    _query = '';
    _status = null;
    notifyListeners();
  }

  void clearHistoryFilters() {
    if (_historyCellId == null && _historyPeriod == HistoryPeriod.all) return;
    _historyCellId = null;
    _historyPeriod = HistoryPeriod.all;
    notifyListeners();
  }
}
