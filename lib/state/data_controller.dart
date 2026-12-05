import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/data_exceptions.dart';
import '../data/data_source.dart';
import '../models/cell_snapshot.dart';
import '../models/order_mark.dart';
import '../utils/clock.dart';

/// Состояние первой загрузки данных.
enum DataLoadState { loading, ready, error }

/// Хранит последние данные из DataSource и сообщает экранам о загрузке,
/// ошибке и офлайне. Данные только в памяти, на диск не сохраняются.
///
/// Если обновление не удалось, а данные уже были, они остаются на экране,
/// а [isOffline] становится true (экран показывает пометку).
class DataController extends ChangeNotifier {
  DataController({required this.source, Clock? clock})
      : _clock = clock ?? DateTime.now;

  final DataSource source;
  final Clock _clock;

  List<CellReading> _readings = const [];
  List<OrderMark> _orderMarks = const [];
  DataLoadState _state = DataLoadState.loading;
  bool _isOffline = false;
  bool _hasData = false;
  bool _refreshing = false;
  bool _disposed = false;
  String? _errorMessage;
  DateTime? _lastUpdatedAt;
  Timer? _timer;

  DataLoadState get state => _state;

  /// Последнее обновление не удалось, показаны прежние данные.
  bool get isOffline => _isOffline;
  String? get errorMessage => _errorMessage;
  DateTime? get lastUpdatedAt => _lastUpdatedAt;
  List<OrderMark> get orderMarks => _orderMarks;

  OrderMark? orderMarkFor(String cellId) {
    for (final mark in _orderMarks) {
      if (mark.cellId == cellId) return mark;
    }
    return null;
  }

  /// Карточки с вычисленными количеством и статусом на момент [now].
  List<CellSnapshot> snapshots([DateTime? now]) {
    final moment = now ?? _clock();
    return [
      for (final reading in _readings)
        CellSnapshot.from(reading.cell, reading.measurement, moment),
    ];
  }

  Future<void> refresh() async {
    if (_refreshing || _disposed) return;
    _refreshing = true;
    try {
      final readings = await source.fetchReadings();
      final marks = await source.fetchOrderMarks();
      _readings = readings;
      _orderMarks = marks;
      _hasData = true;
      _state = DataLoadState.ready;
      _isOffline = false;
      _errorMessage = null;
      _lastUpdatedAt = _clock();
    } on DataSourceException catch (e) {
      _errorMessage = e.message;
      if (_hasData) {
        _isOffline = true;
      } else {
        _state = DataLoadState.error;
      }
    } finally {
      _refreshing = false;
    }
    _notify();
  }

  /// Кнопка «Повторить»: возвращает состояние загрузки и обновляет данные.
  Future<void> retry() {
    if (!_hasData) {
      _state = DataLoadState.loading;
      _errorMessage = null;
      _notify();
    }
    return refresh();
  }

  void startPolling(Duration interval) {
    stopPolling();
    _timer = Timer.periodic(interval, (_) => refresh());
  }

  void stopPolling() {
    _timer?.cancel();
    _timer = null;
  }

  /// Выполняет действие (запись через DataSource) и обновляет данные.
  /// Ошибки действия передаются вызывающему коду.
  Future<T> run<T>(Future<T> Function() action) async {
    final result = await action();
    await refresh();
    return result;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    stopPolling();
    source.dispose();
    super.dispose();
  }
}
