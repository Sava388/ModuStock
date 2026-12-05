import 'package:flutter/foundation.dart';

import '../data/app_settings.dart';
import '../data/secret_store.dart';

/// Настройки приложения и ключ API.
class SettingsController extends ChangeNotifier {
  SettingsController({
    required SettingsStore store,
    required SecretStore secrets,
  })  : _store = store,
        _secrets = secrets,
        _settings = store.load();

  final SettingsStore _store;
  final SecretStore _secrets;
  AppSettings _settings;

  AppSettings get settings => _settings;

  Future<void> update(AppSettings next) async {
    _settings = next.sanitized();
    await _store.save(_settings);
    notifyListeners();
  }

  Future<String?> readApiKey() => _secrets.read(SecretKeys.apiKey);

  /// Пустая строка удаляет ключ.
  Future<void> saveApiKey(String value) async {
    final text = value.trim();
    if (text.isEmpty) {
      await _secrets.delete(SecretKeys.apiKey);
    } else {
      await _secrets.write(SecretKeys.apiKey, text);
    }
    notifyListeners();
  }
}
