import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/cell.dart';
import '../models/event.dart';
import '../models/measurement.dart';
import '../models/order_mark.dart';
import '../models/role.dart';
import 'data_exceptions.dart';
import 'data_source.dart';
import 'validators.dart';

/// Источник данных на основе REST API (ожидаемые ручки описаны в
/// docs/API_CONTRACT.md). Все запросы содержат заголовок X-API-Key.
///
/// Массу ячейки вручную через API изменить нельзя: коррекция отправляется
/// событием «коррекция администратора», а изменение тары и массы детали — калибровкой.
class ApiDataSource implements DataSource {
  ApiDataSource({
    required String baseUrl,
    required Future<String?> Function() apiKeyProvider,
    http.Client? client,
    Duration timeout = const Duration(seconds: 8),
  })  : _baseUri = _parseBase(baseUrl),
        _apiKeyProvider = apiKeyProvider,
        _client = client ?? http.Client(),
        _timeout = timeout;

  final Uri? _baseUri;
  final Future<String?> Function() _apiKeyProvider;
  final http.Client _client;
  final Duration _timeout;

  static Uri? _parseBase(String raw) {
    final text = raw.trim();
    final cleaned =
        text.endsWith('/') ? text.substring(0, text.length - 1) : text;
    final uri = Uri.tryParse(cleaned);
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    return uri;
  }

  // ---------------------------------------------------------------- чтение

  @override
  Future<List<CellReading>> fetchReadings() async {
    final data = await _request('GET', '/api/v1/cells');
    return _parse<List<CellReading>>(
      data,
      (d) => [for (final item in _list(d)) _toReading(item)],
    );
  }

  @override
  Future<CellReading> fetchReading(String cellId) async {
    final data = await _request('GET', _cellPath(cellId));
    return _parse<CellReading>(data, _toReading);
  }

  @override
  Future<List<Measurement>> fetchMeasurementHistory(
    String cellId, {
    DateTime? since,
    int limit = 200,
  }) async {
    final data = await _request(
      'GET',
      '${_cellPath(cellId)}/measurements',
      query: {
        if (since != null) 'since': since.toUtc().toIso8601String(),
        'limit': '$limit',
      },
    );
    return _parse<List<Measurement>>(
      data,
      (d) => [for (final m in _list(d)) Measurement.fromJson(_map(m))],
    );
  }

  @override
  Future<List<Event>> fetchEvents({
    String? cellId,
    DateTime? from,
    DateTime? to,
    int limit = 200,
  }) async {
    final data = await _request(
      'GET',
      '/api/v1/events',
      query: {
        if (cellId != null) 'cell_id': cellId,
        if (from != null) 'from': from.toUtc().toIso8601String(),
        if (to != null) 'to': to.toUtc().toIso8601String(),
        'limit': '$limit',
      },
    );
    return _parse<List<Event>>(
      data,
      (d) => [for (final e in _list(d)) Event.fromJson(_map(e))],
    );
  }

  @override
  Future<List<OrderMark>> fetchOrderMarks() async {
    final data = await _request('GET', '/api/v1/purchases');
    return _parse<List<OrderMark>>(
      data,
      (d) => [for (final m in _list(d)) OrderMark.fromJson(_map(m))],
    );
  }

  // --------------------------------------------------------------- запись

  @override
  Future<Cell> createCell(Cell cell, {required Role actor}) async {
    validateCell(cell);
    final data = await _request(
      'POST',
      '/api/v1/cells',
      body: _createBody(cell, actor),
    );
    return _parse<Cell>(data, (d) => Cell.fromJson(_map(d)));
  }

  /// Тару и массу детали не отправляет: они меняются только калибровкой.
  /// Погрешность веса отправляется.
  @override
  Future<Cell> updateCell(Cell cell, {required Role actor}) async {
    validateCell(cell);
    final data = await _request(
      'PATCH',
      _cellPath(cell.id),
      body: _updateBody(cell, actor),
    );
    return _parse<Cell>(data, (d) => Cell.fromJson(_map(d)));
  }

  @override
  Future<void> deleteCell(String cellId, {required Role actor}) async {
    await _request(
      'DELETE',
      _cellPath(cellId),
      query: {'actor_role': actor.json},
    );
  }

  @override
  Future<Cell> setMinStock(
    String cellId,
    int minStock, {
    required Role actor,
  }) async {
    validateMinStock(minStock);
    final data = await _request(
      'PATCH',
      _cellPath(cellId),
      body: {'min_stock': minStock, 'actor_role': actor.json},
    );
    return _parse<Cell>(data, (d) => Cell.fromJson(_map(d)));
  }

  @override
  Future<Event> addManualMark({
    required String cellId,
    required int delta,
    required String comment,
    required Role actor,
  }) async {
    if (delta == 0) {
      throw const ValidationException('Укажите количество деталей');
    }
    final text = requireComment(comment);
    final data = await _request(
      'POST',
      '${_cellPath(cellId)}/manual-marks',
      body: {'delta': delta, 'comment': text, 'actor_role': actor.json},
    );
    return _parse<Event>(data, (d) => Event.fromJson(_map(d)));
  }

  /// Сервер не меняет массу: только записывает событие коррекции.
  @override
  Future<Event> applyAdminCorrection({
    required String cellId,
    required int newCount,
    required String comment,
    required Role actor,
  }) async {
    if (newCount < 0) {
      throw const ValidationException('Количество не может быть отрицательным');
    }
    final text = requireComment(comment);
    final data = await _request(
      'POST',
      '${_cellPath(cellId)}/corrections',
      body: {'new_count': newCount, 'comment': text, 'actor_role': actor.json},
    );
    return _parse<Event>(data, (d) => Event.fromJson(_map(d)));
  }

  @override
  Future<Cell> calibrate({
    required String cellId,
    required double tareG,
    required double unitMassG,
    required Role actor,
  }) async {
    validateCalibration(tareG: tareG, unitMassG: unitMassG);
    final data = await _request(
      'POST',
      '${_cellPath(cellId)}/calibration',
      body: {
        'tare_g': tareG,
        'unit_mass_g': unitMassG,
        'actor_role': actor.json,
      },
    );
    return _parse<Cell>(data, (d) => Cell.fromJson(_map(d)));
  }

  @override
  Future<OrderMark?> setOrdered(
    String cellId, {
    required bool ordered,
    required Role actor,
  }) async {
    final data = await _request(
      'PUT',
      '/api/v1/purchases/${Uri.encodeComponent(cellId)}/ordered',
      body: {'ordered': ordered, 'actor_role': actor.json},
    );
    if (!ordered || data == null) return null;
    return _parse<OrderMark>(data, (d) => OrderMark.fromJson(_map(d)));
  }

  @override
  void dispose() {
    _client.close();
  }

  // ------------------------------------------------------------ внутреннее

  String _cellPath(String cellId) =>
      '/api/v1/cells/${Uri.encodeComponent(cellId)}';

  /// Тело создания ячейки: включает тару, массу детали и погрешность веса.
  Map<String, dynamic> _createBody(Cell cell, Role actor) => {
        'name': cell.name,
        'material': cell.material,
        'unit': cell.unit,
        'min_stock': cell.minStock,
        'tare_g': cell.tareG,
        'unit_mass_g': cell.unitMassG,
        'weight_error_g': cell.weightErrorG,
        'location': cell.location,
        'icon_key': cell.iconKey,
        'actor_role': actor.json,
      };

  /// Тело изменения ячейки: без тары и массы детали (это калибровка).
  Map<String, dynamic> _updateBody(Cell cell, Role actor) => {
        'name': cell.name,
        'material': cell.material,
        'unit': cell.unit,
        'min_stock': cell.minStock,
        'weight_error_g': cell.weightErrorG,
        'location': cell.location,
        'icon_key': cell.iconKey,
        'actor_role': actor.json,
      };

  Uri _uri(String path, Map<String, String>? query) {
    final base = _baseUri;
    if (base == null) {
      throw const NetworkException(
        'Укажите корректный адрес сервера в настройках',
      );
    }
    return base.replace(
      path: '${base.path}$path',
      queryParameters: (query == null || query.isEmpty) ? null : query,
    );
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final request = http.Request(method, _uri(path, query));
    request.headers['Accept'] = 'application/json';
    final key = await _apiKeyProvider();
    if (key != null && key.isNotEmpty) {
      request.headers['X-API-Key'] = key;
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    return _handle(await _send(request));
  }

  /// Сетевые сбои (таймаут, обрыв, ошибка клиента) превращаются в
  /// NetworkException. Программные ошибки (Error) пробрасываются дальше.
  Future<http.Response> _send(http.Request request) async {
    try {
      final streamed = await _client.send(request).timeout(_timeout);
      return await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException {
      throw const NetworkException('Сервер не ответил вовремя');
    } on Exception {
      throw const NetworkException();
    }
  }

  dynamic _handle(http.Response response) {
    final code = response.statusCode;
    if (code >= 200 && code < 300) {
      if (code == 204 || response.bodyBytes.isEmpty) return null;
      try {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        throw const ServerException('Некорректный ответ сервера');
      }
    }
    final detail = _detail(response);
    if (code == 404) throw NotFoundException(detail ?? 'Не найдено');
    if (code == 400 || code == 409 || code == 422) {
      throw ValidationException(detail ?? 'Некорректные данные');
    }
    if (code == 401 || code == 403) {
      throw ServerException(
        'Доступ запрещён. Проверьте ключ API',
        statusCode: code,
      );
    }
    throw ServerException(
      detail ?? 'Ошибка сервера ($code)',
      statusCode: code,
    );
  }

  /// Текст ошибки из полей detail или message (формат FastAPI), если они строки.
  String? _detail(http.Response response) {
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is Map<String, dynamic>) {
        final value = data['detail'] ?? data['message'];
        if (value is String && value.trim().isNotEmpty) return value;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  T _parse<T>(dynamic data, T Function(dynamic) convert) {
    try {
      return convert(data);
    } catch (_) {
      throw const ServerException('Некорректный ответ сервера');
    }
  }

  Map<String, dynamic> _map(dynamic value) =>
      (value as Map).cast<String, dynamic>();

  List<dynamic> _list(dynamic value) => value as List<dynamic>;

  CellReading _toReading(dynamic raw) {
    final json = _map(raw);
    final latest = json['latest_measurement'];
    return CellReading(
      cell: Cell.fromJson(json),
      measurement: latest == null ? null : Measurement.fromJson(_map(latest)),
    );
  }
}
