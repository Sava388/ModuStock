import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/utils/server_url.dart';

void main() {
  group('validateServerUrl', () {
    test('https принимается для любого хоста', () {
      final check = validateServerUrl('https://example.com/api');
      expect(check.isValid, isTrue);
      expect(check.uri!.host, 'example.com');
    });

    test('http принимается для локальной сети', () {
      final check = validateServerUrl(' http://192.168.0.100:8000/ ');
      expect(check.isValid, isTrue);
      expect(check.uri.toString(), 'http://192.168.0.100:8000');
      expect(validateServerUrl('http://10.0.2.2:8000').isValid, isTrue);
      expect(validateServerUrl('http://localhost:8000').isValid, isTrue);
    });

    test('http для внешнего хоста отклоняется с подсказкой про https', () {
      final check = validateServerUrl('http://example.com');
      expect(check.isValid, isFalse);
      expect(check.error, contains('https://'));
    });

    test('пустой и некорректный адрес отклоняется', () {
      expect(validateServerUrl('').isValid, isFalse);
      expect(validateServerUrl('   ').isValid, isFalse);
      expect(validateServerUrl('example.com').isValid, isFalse);
      expect(validateServerUrl('192.168.0.100:8000').isValid, isFalse);
      expect(validateServerUrl('ftp://192.168.0.100').isValid, isFalse);
    });

    test('параметры и якорь в адресе отклоняются', () {
      expect(validateServerUrl('https://example.com?a=1').isValid, isFalse);
      expect(validateServerUrl('https://example.com#x').isValid, isFalse);
    });
  });

  group('isLocalHost', () {
    test('локальные адреса', () {
      for (final host in [
        'localhost',
        'school.local',
        '::1',
        '10.0.2.2',
        '127.0.0.1',
        '172.16.5.1',
        '172.31.255.255',
        '192.168.1.1',
      ]) {
        expect(isLocalHost(host), isTrue, reason: host);
      }
    });

    test('нелокальные и некорректные адреса', () {
      for (final host in [
        'example.com',
        '8.8.8.8',
        '172.32.0.1',
        '172.15.0.1',
        '192.169.0.1',
        '256.1.1.1',
        '10.0.0',
      ]) {
        expect(isLocalHost(host), isFalse, reason: host);
      }
    });
  });
}
