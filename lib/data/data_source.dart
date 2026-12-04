import '../models/cell.dart';
import '../models/event.dart';
import '../models/measurement.dart';
import '../models/order_mark.dart';
import '../models/role.dart';

/// Ячейка и её последнее измерение (null, если измерений ещё не было).
class CellReading {
  const CellReading({required this.cell, this.measurement});

  final Cell cell;
  final Measurement? measurement;
}

/// Источник данных приложения. Экраны работают только с этим интерфейсом,
/// поэтому переход с демо-данных на сервер не требует переделки экранов.
///
/// Количество и статус источник не вычисляет: они считаются по массе
/// функциями из lib/utils/calculations.dart.
///
/// Проверку прав выполняет обёртка AuthorizedDataSource (этап 4), сами
/// реализации роль не проверяют. Любой метод может бросить
/// DataSourceException (см. data_exceptions.dart).
abstract class DataSource {
  /// Все ячейки с последними измерениями.
  Future<List<CellReading>> fetchReadings();

  /// Одна ячейка с последним измерением. NotFoundException, если её нет.
  Future<CellReading> fetchReading(String cellId);

  /// История измерений для графика, от старых к новым.
  Future<List<Measurement>> fetchMeasurementHistory(
    String cellId, {
    DateTime? since,
    int limit = 200,
  });

  /// События истории, новые первыми. Фильтры по ячейке и периоду.
  Future<List<Event>> fetchEvents({
    String? cellId,
    DateTime? from,
    DateTime? to,
    int limit = 200,
  });

  /// Отметки «заказано».
  Future<List<OrderMark>> fetchOrderMarks();

  /// Создаёт ячейку. Поле id игнорируется: идентификатор назначает источник.
  Future<Cell> createCell(Cell cell, {required Role actor});

  /// Изменяет название, материал, единицы, минимальный запас и т. п.
  Future<Cell> updateCell(Cell cell, {required Role actor});

  Future<void> deleteCell(String cellId, {required Role actor});

  /// Меняет только минимальный запас (доступно закупщику).
  /// ValidationException, если запас отрицательный.
  Future<Cell> setMinStock(String cellId, int minStock, {required Role actor});

  /// Ручная отметка «взял/положил»: [delta] со знаком, не равна нулю.
  /// Не меняет массу и количество. Комментарий обязателен
  /// (ValidationException). Событие получает статус «ожидает подтверждения».
  Future<Event> addManualMark({
    required String cellId,
    required int delta,
    required String comment,
    required Role actor,
  });

  /// Коррекция администратора с обязательным комментарием.
  /// Демо-источник меняет массу так, чтобы количество стало [newCount].
  /// Серверный источник массу не меняет и записывает событие коррекции.
  Future<Event> applyAdminCorrection({
    required String cellId,
    required int newCount,
    required String comment,
    required Role actor,
  });

  /// Сохраняет результат калибровки. ValidationException, если масса
  /// детали не положительна или тара отрицательна.
  Future<Cell> calibrate({
    required String cellId,
    required double tareG,
    required double unitMassG,
    required Role actor,
  });

  /// Ставит или снимает отметку «заказано». При снятии возвращает null.
  Future<OrderMark?> setOrdered(
    String cellId, {
    required bool ordered,
    required Role actor,
  });

  /// Освобождает ресурсы (таймеры, HTTP-клиент).
  void dispose();
}
