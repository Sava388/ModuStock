import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:modustock/data/api_data_source.dart';
import 'package:modustock/models/cell.dart';
import 'package:modustock/models/role.dart';

http.Response _json(Object body, [int status = 200]) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

const Map<String, Object> _cellJson = {
  'id': 'CELL-001',
  'name': 'Гайки М4',
  'material': 'Гайки М4',
  'unit': 'шт.',
  'min_stock': 20,
  'tare_g': 34,
  'unit_mass_g': 1.8,
  'weight_error_g': 0.5,
  'location': 'Верстак №2',
  'icon_key': 'hardware',
};

void main() {
  ApiDataSource buildApi(MockClientHandler handler) => ApiDataSource(
        baseUrl: 'http://192.168.0.100:8000',
        apiKeyProvider: () async => 'secret',
        client: MockClient(handler),
      );

  test('fetchReadings читает weight_error_g и подставляет 0, если ключа нет',
      () async {
    final withoutKey = Map<String, Object>.of(_cellJson)
      ..remove('weight_error_g')
      ..['id'] = 'CELL-002';
    final source = buildApi(
      (_) async => _json([_cellJson, withoutKey]),
    );
    final readings = await source.fetchReadings();
    expect(readings[0].cell.weightErrorG, 0.5);
    expect(readings[1].cell.weightErrorG, 0);
    source.dispose();
  });

  test('PATCH ячейки отправляет weight_error_g, но не тару и массу детали',
      () async {
    late http.Request seen;
    final source = buildApi((request) async {
      seen = request;
      return _json(_cellJson);
    });
    final cell = Cell.fromJson(_cellJson).copyWith(weightErrorG: 0.7);
    await source.updateCell(cell, actor: Role.admin);
    final body = jsonDecode(seen.body) as Map<String, dynamic>;
    expect(seen.method, 'PATCH');
    expect(body['weight_error_g'], 0.7);
    expect(body.containsKey('tare_g'), isFalse);
    expect(body.containsKey('unit_mass_g'), isFalse);
    source.dispose();
  });

  test('POST создания ячейки отправляет weight_error_g', () async {
    late http.Request seen;
    final source = buildApi((request) async {
      seen = request;
      return _json(_cellJson, 201);
    });
    final cell = Cell.fromJson(_cellJson);
    await source.createCell(cell, actor: Role.admin);
    final body = jsonDecode(seen.body) as Map<String, dynamic>;
    expect(seen.method, 'POST');
    expect(body['weight_error_g'], 0.5);
    expect(body['tare_g'], 34);
    source.dispose();
  });
}
