import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/data/app_settings.dart';
import 'package:modustock/data/secret_store.dart';
import 'package:modustock/state/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SettingsStore> storeWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    return SettingsStore(await SharedPreferences.getInstance());
  }

  group('SettingsStore', () {
    test('значения по умолчанию', () async {
      final settings = (await storeWith({})).load();
      expect(settings.demoMode, isTrue);
      expect(settings.serverUrl, '');
      expect(settings.refreshIntervalSec, 5);
      expect(settings.purchaseMultiplier, 2.0);
      expect(settings.theme, ThemePreference.system);
    });

    test('сохранение и чтение', () async {
      final store = await storeWith({});
      await store.save(const AppSettings(
        demoMode: false,
        serverUrl: '  http://192.168.0.100:8000  ',
        refreshIntervalSec: 10,
        purchaseMultiplier: 3,
        theme: ThemePreference.dark,
      ));
      final loaded = store.load();
      expect(loaded.demoMode, isFalse);
      expect(loaded.serverUrl, 'http://192.168.0.100:8000');
      expect(loaded.refreshIntervalSec, 10);
      expect(loaded.purchaseMultiplier, 3.0);
      expect(loaded.theme, ThemePreference.dark);
    });

    test('значения приводятся к допустимым границам', () {
      expect(
        const AppSettings(refreshIntervalSec: 1).sanitized().refreshIntervalSec,
        2,
      );
      expect(
        const AppSettings(refreshIntervalSec: 500).sanitized().refreshIntervalSec,
        60,
      );
      expect(
        const AppSettings(purchaseMultiplier: 0.1)
            .sanitized()
            .purchaseMultiplier,
        1.0,
      );
      expect(
        const AppSettings(purchaseMultiplier: 99)
            .sanitized()
            .purchaseMultiplier,
        10.0,
      );
      expect(
        AppSettings(purchaseMultiplier: double.nan).sanitized().purchaseMultiplier,
        2.0,
      );
    });

    test('неизвестная тема заменяется на системную', () async {
      final store = await storeWith({SettingsStore.keyTheme: 'rainbow'});
      expect(store.load().theme, ThemePreference.system);
    });
  });

  group('SettingsController и SecretStore', () {
    test('update сохраняет настройки и уведомляет слушателей', () async {
      final controller = SettingsController(
        store: await storeWith({}),
        secrets: InMemorySecretStore(),
      );
      var notified = 0;
      controller.addListener(() => notified += 1);
      await controller.update(
        controller.settings.copyWith(demoMode: false, refreshIntervalSec: 1),
      );
      expect(controller.settings.demoMode, isFalse);
      expect(controller.settings.refreshIntervalSec, 2);
      expect(notified, 1);
    });

    test('ключ API хранится в SecretStore, пустое значение удаляет его',
        () async {
      final secrets = InMemorySecretStore();
      final controller = SettingsController(
        store: await storeWith({}),
        secrets: secrets,
      );
      await controller.saveApiKey('  secret  ');
      expect(await controller.readApiKey(), 'secret');
      expect(await secrets.read(SecretKeys.apiKey), 'secret');
      await controller.saveApiKey('   ');
      expect(await controller.readApiKey(), isNull);
    });

    test('ключ API не попадает в shared_preferences', () async {
      final store = await storeWith({});
      final controller = SettingsController(
        store: store,
        secrets: InMemorySecretStore(),
      );
      await controller.saveApiKey('secret');
      await controller.update(controller.settings.copyWith(serverUrl: 'x'));
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys()) {
        expect(prefs.get(key).toString().contains('secret'), isFalse);
      }
    });
  });
}
