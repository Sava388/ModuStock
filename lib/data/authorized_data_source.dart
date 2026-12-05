import '../models/cell.dart';
import '../models/event.dart';
import '../models/measurement.dart';
import '../models/order_mark.dart';
import '../models/permissions.dart';
import '../models/role.dart';
import 'data_exceptions.dart';
import 'data_source.dart';

/// Возвращает роль текущей сессии или null, если вход не выполнен.
typedef RoleProvider = Role? Function();

bool _anyone(Permissions permissions) => true;

/// Обёртка над DataSource: проверяет права роли перед каждым вызовом.
///
/// Параметр actor из вызова игнорируется: во внутренний источник всегда
/// передаётся роль текущей сессии, поэтому подменить роль нельзя.
class AuthorizedDataSource implements DataSource {
  AuthorizedDataSource({
    required DataSource inner,
    required RoleProvider roleProvider,
  })  : _inner = inner,
        _roleProvider = roleProvider;

  final DataSource _inner;
  final RoleProvider _roleProvider;

  Role _require(bool Function(Permissions) allowed, String action) {
    final role = _roleProvider();
    if (role == null) {
      throw const PermissionDeniedException('Сначала выберите роль');
    }
    if (!allowed(Permissions.forRole(role))) {
      throw PermissionDeniedException('Недостаточно прав: $action');
    }
    return role;
  }

  @override
  Future<List<CellReading>> fetchReadings() async {
    _require(_anyone, 'просмотр остатков');
    return _inner.fetchReadings();
  }

  @override
  Future<CellReading> fetchReading(String cellId) async {
    _require(_anyone, 'просмотр ячейки');
    return _inner.fetchReading(cellId);
  }

  @override
  Future<List<Measurement>> fetchMeasurementHistory(
    String cellId, {
    DateTime? since,
    int limit = 200,
  }) async {
    _require(_anyone, 'просмотр графика');
    return _inner.fetchMeasurementHistory(cellId, since: since, limit: limit);
  }

  @override
  Future<List<Event>> fetchEvents({
    String? cellId,
    DateTime? from,
    DateTime? to,
    int limit = 200,
  }) async {
    _require(_anyone, 'просмотр истории');
    return _inner.fetchEvents(
      cellId: cellId,
      from: from,
      to: to,
      limit: limit,
    );
  }

  @override
  Future<List<OrderMark>> fetchOrderMarks() async {
    _require(_anyone, 'просмотр отметок заказа');
    return _inner.fetchOrderMarks();
  }

  @override
  Future<Cell> createCell(Cell cell, {required Role actor}) async {
    final role = _require((p) => p.canEditCells, 'создание ячейки');
    return _inner.createCell(cell, actor: role);
  }

  @override
  Future<Cell> updateCell(Cell cell, {required Role actor}) async {
    final role = _require((p) => p.canEditCells, 'изменение ячейки');
    return _inner.updateCell(cell, actor: role);
  }

  @override
  Future<void> deleteCell(String cellId, {required Role actor}) async {
    final role = _require((p) => p.canEditCells, 'удаление ячейки');
    await _inner.deleteCell(cellId, actor: role);
  }

  @override
  Future<Cell> setMinStock(
    String cellId,
    int minStock, {
    required Role actor,
  }) async {
    final role = _require((p) => p.canEditMinStock, 'изменение минимального запаса');
    return _inner.setMinStock(cellId, minStock, actor: role);
  }

  @override
  Future<Event> addManualMark({
    required String cellId,
    required int delta,
    required String comment,
    required Role actor,
  }) async {
    final role = _require((p) => p.canMarkManual, 'ручная отметка');
    return _inner.addManualMark(
      cellId: cellId,
      delta: delta,
      comment: comment,
      actor: role,
    );
  }

  @override
  Future<Event> applyAdminCorrection({
    required String cellId,
    required int newCount,
    required String comment,
    required Role actor,
  }) async {
    final role = _require((p) => p.canCorrectStock, 'коррекция остатка');
    return _inner.applyAdminCorrection(
      cellId: cellId,
      newCount: newCount,
      comment: comment,
      actor: role,
    );
  }

  @override
  Future<Cell> calibrate({
    required String cellId,
    required double tareG,
    required double unitMassG,
    required Role actor,
  }) async {
    final role = _require((p) => p.canCalibrate, 'калибровка');
    return _inner.calibrate(
      cellId: cellId,
      tareG: tareG,
      unitMassG: unitMassG,
      actor: role,
    );
  }

  @override
  Future<OrderMark?> setOrdered(
    String cellId, {
    required bool ordered,
    required Role actor,
  }) async {
    final role = _require((p) => p.canMarkOrdered, 'отметка «заказано»');
    return _inner.setOrdered(cellId, ordered: ordered, actor: role);
  }

  @override
  void dispose() {
    _inner.dispose();
  }
}
