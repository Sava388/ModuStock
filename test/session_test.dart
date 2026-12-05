import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/data/data_exceptions.dart';
import 'package:modustock/data/pin_store.dart';
import 'package:modustock/data/secret_store.dart';
import 'package:modustock/models/role.dart';
import 'package:modustock/state/session_controller.dart';

void main() {
  late InMemorySecretStore secrets;
  late PinStore pins;
  var now = DateTime(2026, 12, 4, 12);

  setUp(() async {
    now = DateTime(2026, 12, 4, 12);
    secrets = InMemorySecretStore();
    pins = PinStore(secrets);
    await pins.ensureDefaults();
  });

  SessionController newSession() =>
      SessionController(pins: pins, clock: () => now);

  group('PinStore', () {
    test('ensureDefaults записывает демо-PIN и не затирает свой', () async {
      expect(await pins.verify(Role.employee, '1111'), isTrue);
      expect(await pins.verify(Role.purchaser, '2222'), isTrue);
      expect(await pins.verify(Role.admin, '3333'), isTrue);
      await pins.setPin(Role.admin, '4321');
      await pins.ensureDefaults();
      expect(await pins.verify(Role.admin, '4321'), isTrue);
      expect(await pins.verify(Role.admin, '3333'), isFalse);
    });

    test('isDefault различает демо-PIN и свой', () async {
      expect(await pins.isDefault(Role.admin), isTrue);
      await pins.setPin(Role.admin, '4321');
      expect(await pins.isDefault(Role.admin), isFalse);
    });

    test('setPin принимает только 4 цифры', () async {
      await expectLater(
        pins.setPin(Role.admin, '12'),
        throwsA(isA<ValidationException>()),
      );
      await expectLater(
        pins.setPin(Role.admin, '12a4'),
        throwsA(isA<ValidationException>()),
      );
      await pins.setPin(Role.admin, '0007');
      expect(await pins.verify(Role.admin, '0007'), isTrue);
    });

    test('PIN одной роли не подходит другой', () async {
      expect(await pins.verify(Role.employee, '3333'), isFalse);
    });
  });

  group('SessionController', () {
    test('верный PIN входит в роль и уведомляет слушателей', () async {
      final session = newSession();
      var notified = 0;
      session.addListener(() => notified += 1);
      expect(session.isLoggedIn, isFalse);
      expect(session.permissions, isNull);
      expect(await session.login(Role.purchaser, '2222'), LoginResult.success);
      expect(session.role, Role.purchaser);
      expect(session.permissions?.canViewPurchase, isTrue);
      expect(notified, 1);
    });

    test('неверный PIN не входит', () async {
      final session = newSession();
      expect(await session.login(Role.admin, '0000'), LoginResult.wrongPin);
      expect(session.isLoggedIn, isFalse);
    });

    test('после 5 неверных попыток вход блокируется на 30 секунд', () async {
      final session = newSession();
      for (var i = 0; i < 4; i++) {
        expect(await session.login(Role.admin, '0000'), LoginResult.wrongPin);
      }
      expect(await session.login(Role.admin, '0000'), LoginResult.locked);
      expect(session.lockRemaining(), isNotNull);
      expect(await session.login(Role.admin, '3333'), LoginResult.locked);
      expect(session.isLoggedIn, isFalse);
      now = now.add(const Duration(seconds: 31));
      expect(session.lockRemaining(), isNull);
      expect(await session.login(Role.admin, '3333'), LoginResult.success);
    });

    test('logout сбрасывает роль', () async {
      final session = newSession();
      await session.login(Role.employee, '1111');
      var notified = 0;
      session.addListener(() => notified += 1);
      session.logout();
      expect(session.role, isNull);
      expect(notified, 1);
      session.logout();
      expect(notified, 1);
    });
  });
}
