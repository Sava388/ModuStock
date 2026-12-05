import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/utils/id_generator.dart';

void main() {
  test('идентификаторы последовательные и уникальные', () {
    final generator = IdGenerator();
    final ids = [generator.next(), generator.next(), generator.next()];
    expect(ids, ['EV-000001', 'EV-000002', 'EV-000003']);
    expect(ids.toSet().length, 3);
  });

  test('префикс настраивается', () {
    final generator = IdGenerator(prefix: 'P');
    expect(generator.next(), 'P-000001');
  });
}
