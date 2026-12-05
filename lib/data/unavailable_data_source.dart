import '../models/cell.dart';
import '../models/event.dart';
import '../models/measurement.dart';
import '../models/order_mark.dart';
import '../models/role.dart';
import 'data_exceptions.dart';
import 'data_source.dart';

/// Источник-заглушка: используется, когда сервер не настроен (например,
/// адрес пустой или некорректный). Любой метод отвечает ValidationException
/// с понятным текстом, который экран показывает пользователю.
class UnavailableDataSource implements DataSource {
  const UnavailableDataSource(this.message);

  final String message;

  Future<T> _fail<T>() => Future<T>.error(ValidationException(message));

  @override
  Future<List<CellReading>> fetchReadings() => _fail();

  @override
  Future<CellReading> fetchReading(String cellId) => _fail();

  @override
  Future<List<Measurement>> fetchMeasurementHistory(
    String cellId, {
    DateTime? since,
    int limit = 200,
  }) =>
      _fail();

  @override
  Future<List<Event>> fetchEvents({
    String? cellId,
    DateTime? from,
    DateTime? to,
    int limit = 200,
  }) =>
      _fail();

  @override
  Future<List<OrderMark>> fetchOrderMarks() => _fail();

  @override
  Future<Cell> createCell(Cell cell, {required Role actor}) => _fail();

  @override
  Future<Cell> updateCell(Cell cell, {required Role actor}) => _fail();

  @override
  Future<void> deleteCell(String cellId, {required Role actor}) => _fail();

  @override
  Future<Cell> setMinStock(
    String cellId,
    int minStock, {
    required Role actor,
  }) =>
      _fail();

  @override
  Future<Event> addManualMark({
    required String cellId,
    required int delta,
    required String comment,
    required Role actor,
  }) =>
      _fail();

  @override
  Future<Event> applyAdminCorrection({
    required String cellId,
    required int newCount,
    required String comment,
    required Role actor,
  }) =>
      _fail();

  @override
  Future<Cell> calibrate({
    required String cellId,
    required double tareG,
    required double unitMassG,
    required Role actor,
  }) =>
      _fail();

  @override
  Future<OrderMark?> setOrdered(
    String cellId, {
    required bool ordered,
    required Role actor,
  }) =>
      _fail();

  @override
  void dispose() {}
}
