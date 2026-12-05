import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:modustock/data/api_data_source.dart';
import 'package:modustock/data/data_exceptions.dart';
import 'package:modustock/models/role.dart';

http.Response jsonResponse(Object body, [int status = 200]) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

ApiDataSource build(
  MockClientHandler handler, {
  String baseUrl = 'http://192.168.0.100:8000',
  String? key = 'secret',
  Duration timeout = const Duration(seconds: 8),
}) {
  return ApiDataSource(
    baseUrl: baseUrl,
    apiKeyProvider: () async => key,
    client: MockClient(handler),
    timeout: timeout,
  );
}

const cellJson = {
  'id': 'CELL-001',
  'name': 'Гайки М4',
  'material': 'Гайки М4',
  'unit': 'шт.',
  'min_stock': 20,
  'tare_g': 34,
  'unit_mass_g': 1.8,
  'location': 'Верстак №2',
  'icon_key': 'hardware',
};

const eventJson = {
  'id': 'EV-1',
  'cell_id': 'CELL-001',
  'type': 'manual_mark',
  'timestamp': '2026-12-04T12:00:00Z',
  'delta': -5,
  'count_after': 91,
  'actor_role': 'employee',
  'comment': 'ок',
  'confirmation': 'pending',
};

void main() {
  group('чтение', () {
    test('список ячеек: заголовок ключа, путь, UTF-8 и измерение', () async {
      late http.Request seen;
      final source = build((request) async {
        seen = request;
        return jsonResponse([
          {
            ...cellJson,
            'latest_measurement': {
              'cell_id': 'CELL-001',
              'weight_g': 206.8,
              'timestamp': '2026-12-04T12:00:00Z',
              'stable': true,
            },
          },
          {...cellJson, 'id': 'CELL-002', 'latest_measurement': null},
        ]);
      });
      final readings = await source.fetchReadings();
      expect(seen.method, 'GET');
      expect(seen.url.path, '/api/v1/cells');
      expect(seen.headers['X-API-Key'], 'secret');
      expect(readings, hasLength(2));
      expect(readings.first.cell.name, 'Гайки М4');
      expect(readings.first.measurement!.weightG, 206.8);
      expect(readings.last.measurement, isNull);
    });

    test('без ключа заголовок X-API-Key не отправляется', () async {
      late http.Request seen;
      final source = build((request) async {
        seen = request;
        return jsonResponse([]);
      }, key: '');
      await source.fetchReadings();
      expect(seen.headers.containsKey('X-API-Key'), isFalse);
    });

    test('префикс пути в адресе сервера сохраняется', () async {
      late http.Request seen;
      final source = build((request) async {
        seen = request;
        return jsonResponse([]);
      }, baseUrl: 'http://192.168.0.100:8000/modustock/');
      await source.fetchReadings();
      expect(seen.url.path, '/modustock/api/v1/cells');
    });

    test('история измерений и события передают фильтры', () async {
      final seen = <http.Request>[];
      final source = build((request) async {
        seen.add(request);
        return jsonResponse(request.url.path.endsWith('measurements')
            ? [
                {
                  'cell_id': 'CELL-001',
                  'weight_g': 100.0,
                  'timestamp': '2026-12-04T12:00:00Z',
                }
              ]
            : [eventJson]);
      });
      final since = DateTime.utc(2026, 12, 4);
      final history = await source.fetchMeasurementHistory(
        'CELL-001',
        since: since,
        limit: 50,
      );
      final events = await source.fetchEvents(cellId: 'CELL-001', from: since);
      expect(history.single.weightG, 100);
      expect(seen[0].url.path, '/api/v1/cells/CELL-001/measurements');
      expect(seen[0].url.queryParameters['limit'], '50');
      expect(seen[0].url.queryParameters['since'], since.toIso8601String());
      expect(seen[1].url.path, '/api/v1/events');
      expect(seen[1].url.queryParameters['cell_id'], 'CELL-001');
      expect(events.single.confirmation.json, 'pending');
    });
  });

  group('запись', () {
    test('ручная отметка отправляется с комментарием и ролью', () async {
      late http.Request seen;
      final source = build((request) async {
        seen = request;
        return jsonResponse(eventJson, 201);
      });
      final event = await source.addManualMark(
        cellId: 'CELL-001',
        delta: -5,
        comment: '  ок  ',
        actor: Role.employee,
      );
      final body = jsonDecode(seen.body) as Map<String, dynamic>;
      expect(seen.method, 'POST');
      expect(seen.url.path, '/api/v1/cells/CELL-001/manual-marks');
      expect(body['delta'], -5);
      expect(body['comment'], 'ок');
      expect(body['actor_role'], 'employee');
      expect(event.id, 'EV-1');
    });

    test('коррекция и калибровка идут на свои ручки', () async {
      final seen = <http.Request>[];
      final source = build((request) async {
        seen.add(request);
        return jsonResponse(
          request.url.path.endsWith('corrections') ? eventJson : cellJson,
        );
      });
      await source.applyAdminCorrection(
        cellId: 'CELL-001',
        newCount: 60,
        comment: 'Пересчёт',
        actor: Role.admin,
      );
      await source.calibrate(
        cellId: 'CELL-001',
        tareG: 34,
        unitMassG: 1.8,
        actor: Role.admin,
      );
      expect(seen[0].url.path, '/api/v1/cells/CELL-001/corrections');
      expect(jsonDecode(seen[0].body)['new_count'], 60);
      expect(seen[1].url.path, '/api/v1/cells/CELL-001/calibration');
      expect(jsonDecode(seen[1].body)['unit_mass_g'], 1.8);
    });

    test('минимальный запас и удаление', () async {
      final seen = <http.Request>[];
      final source = build((request) async {
        seen.add(request);
        return request.method == 'DELETE'
            ? http.Response('', 204)
            : jsonResponse({...cellJson, 'min_stock': 25});
      });
      final cell = await source.setMinStock(
        'CELL-001',
        25,
        actor: Role.purchaser,
      );
      await source.deleteCell('CELL-001', actor: Role.admin);
      expect(cell.minStock, 25);
      expect(seen[0].method, 'PATCH');
      expect(jsonDecode(seen[0].body)['min_stock'], 25);
      expect(seen[1].method, 'DELETE');
      expect(seen[1].url.path, '/api/v1/cells/CELL-001');
    });

    test('отметка «заказано»: PUT и null при снятии', () async {
      final seen = <http.Request>[];
      final source = build((request) async {
        seen.add(request);
        final ordered = jsonDecode(request.body)['ordered'] == true;
        return ordered
            ? jsonResponse({
                'cell_id': 'CELL-001',
                'ordered_at': '2026-12-04T12:00:00Z',
                'ordered_by': 'purchaser',
              })
            : http.Response('', 204);
      });
      final mark = await source.setOrdered(
        'CELL-001',
        ordered: true,
        actor: Role.purchaser,
      );
      final cleared = await source.setOrdered(
        'CELL-001',
        ordered: false,
        actor: Role.purchaser,
      );
      expect(seen.first.method, 'PUT');
      expect(seen.first.url.path, '/api/v1/purchases/CELL-001/ordered');
      expect(mark!.orderedBy, Role.purchaser);
      expect(cleared, isNull);
    });

    test('проверка данных происходит до запроса к серверу', () async {
      var calls = 0;
      final source = build((request) async {
        calls += 1;
        return jsonResponse(eventJson);
      });
      expect(
        source.addManualMark(
          cellId: 'CELL-001',
          delta: -1,
          comment: ' ',
          actor: Role.employee,
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(
        source.calibrate(
          cellId: 'CELL-001',
          tareG: 1,
          unitMassG: 0,
          actor: Role.admin,
        ),
        throwsA(isA<ValidationException>()),
      );
      await Future<void>.delayed(Duration.zero);
      expect(calls, 0);
    });
  });

  group('ошибки', () {
    test('404 это NotFoundException', () async {
      final source = build((_) async => jsonResponse({'detail': 'нет'}, 404));
      expect(
        source.fetchReading('X'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('422 с detail это ValidationException с текстом сервера', () async {
      final source = build(
        (_) async => jsonResponse({'detail': 'Слишком маленькая масса'}, 422),
      );
      try {
        await source.setMinStock('CELL-001', 1, actor: Role.admin);
        fail('должно быть исключение');
      } on ValidationException catch (e) {
        expect(e.message, 'Слишком маленькая масса');
      }
    });

    test('401 и 500 это ServerException с кодом', () async {
      final unauthorized = build((_) async => http.Response('', 401));
      final broken = build((_) async => http.Response('boom', 500));
      try {
        await unauthorized.fetchReadings();
        fail('должно быть исключение');
      } on ServerException catch (e) {
        expect(e.statusCode, 401);
      }
      try {
        await broken.fetchReadings();
        fail('должно быть исключение');
      } on ServerException catch (e) {
        expect(e.statusCode, 500);
      }
    });

    test('некорректный JSON и неверная структура это ServerException', () async {
      final badJson = build((_) async => http.Response('{not json', 200));
      final badShape = build((_) async => jsonResponse({'oops': 1}));
      expect(badJson.fetchReadings(), throwsA(isA<ServerException>()));
      expect(badShape.fetchReadings(), throwsA(isA<ServerException>()));
    });

    test('ошибка соединения это NetworkException', () async {
      final source = build((_) async => throw http.ClientException('offline'));
      expect(source.fetchReadings(), throwsA(isA<NetworkException>()));
    });

    test('таймаут это NetworkException', () async {
      final source = build(
        (_) async {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          return jsonResponse([]);
        },
        timeout: const Duration(milliseconds: 50),
      );
      expect(source.fetchReadings(), throwsA(isA<NetworkException>()));
    });

    test('некорректный адрес это NetworkException', () async {
      final source = build((_) async => jsonResponse([]), baseUrl: 'not a url');
      expect(source.fetchReadings(), throwsA(isA<NetworkException>()));
    });
  });
}
