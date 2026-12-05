import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:modustock/data/api_data_source.dart';
import 'package:modustock/data/data_exceptions.dart';
import 'package:modustock/data/demo_data_source.dart';
import 'package:modustock/models/cell_snapshot.dart';
import 'package:modustock/models/role.dart';

http.Response jsonResponse(Object body, [int status = 200]) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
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

void main() {
  final now = DateTime.utc(2026, 12, 4, 12);

  DemoDataSource buildDemo() => DemoDataSource(
        clock: () => now,
        autoTick: false,
        random: math.Random(1),
      );

  group('DemoDataSource', () {
    test('updateCell не меняет тару и массу детали', () async {
      final source = buildDemo();
      final before = await source.fetchReading('CELL-004');
      final changed = await source.updateCell(
        before.cell.copyWith(name: 'Болты М5×25', tareG: 999, unitMassG: 9),
        actor: Role.admin,
      );
      expect(changed.name, 'Болты М5×25');
      expect(changed.tareG, before.cell.tareG);
      expect(changed.unitMassG, before.cell.unitMassG);
      final after = await source.fetchReading('CELL-004');
      expect(CellSnapshot.from(after.cell, after.measurement, now).count, 42);
      source.dispose();
    });

    test('tick принимает время параметром', () async {
      final source = buildDemo();
      final at = now.add(const Duration(seconds: 10));
      source.tick(at);
      final reading = await source.fetchReading('CELL-001');
      expect(reading.measurement!.timestamp, at);
      source.dispose();
    });

    test('калибровка пишет числа с десятичной запятой', () async {
      final source = buildDemo();
      await source.calibrate(
        cellId: 'CELL-004',
        tareG: 30,
        unitMassG: 2.5,
        actor: Role.admin,
      );
      final events = await source.fetchEvents(cellId: 'CELL-004');
      expect(events.first.comment, 'Тара 30,0 г, масса детали 2,50 г');
      source.dispose();
    });
  });

  group('ApiDataSource', () {
    ApiDataSource buildApi(MockClientHandler handler) => ApiDataSource(
          baseUrl: 'http://192.168.0.100:8000',
          apiKeyProvider: () async => 'secret',
          client: MockClient(handler),
        );

    test('PATCH ячейки не содержит тару и массу детали', () async {
      late http.Request seen;
      final source = buildApi((request) async {
        seen = request;
        return jsonResponse(cellJson);
      });
      final reading = (await buildApi((_) async => jsonResponse([cellJson]))
              .fetchReadings())
          .first;
      await source.updateCell(reading.cell, actor: Role.admin);
      final body = jsonDecode(seen.body) as Map<String, dynamic>;
      expect(seen.method, 'PATCH');
      expect(body.containsKey('tare_g'), isFalse);
      expect(body.containsKey('unit_mass_g'), isFalse);
      expect(body['name'], 'Гайки М4');
      expect(body['actor_role'], 'admin');
    });

    test('POST создания ячейки содержит тару и массу детали', () async {
      late http.Request seen;
      final source = buildApi((request) async {
        seen = request;
        return jsonResponse(cellJson, 201);
      });
      final reading = (await buildApi((_) async => jsonResponse([cellJson]))
              .fetchReadings())
          .first;
      await source.createCell(reading.cell, actor: Role.admin);
      final body = jsonDecode(seen.body) as Map<String, dynamic>;
      expect(seen.method, 'POST');
      expect(body['tare_g'], 34);
      expect(body['unit_mass_g'], 1.8);
      expect(body.containsKey('id'), isFalse);
    });

    test('программная ошибка не превращается в NetworkException', () async {
      final source = buildApi((_) async => throw StateError('bug'));
      expect(source.fetchReadings(), throwsA(isA<StateError>()));
    });

    test('обычное исключение клиента остаётся NetworkException', () async {
      final source = buildApi(
        (_) async => throw http.ClientException('offline'),
      );
      expect(source.fetchReadings(), throwsA(isA<NetworkException>()));
    });
  });
}
