import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Ключи секретов в хранилище.
abstract final class SecretKeys {
  static const String apiKey = 'api_key';

  /// Префикс ключей PIN-кодов (после него идёт название роли).
  static const String pinPrefix = 'pin_';
}

/// Хранилище секретов (ключ API, PIN-коды).
abstract class SecretStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

/// Реализация на flutter_secure_storage (шифрование средствами Android).
class SecureSecretStore implements SecretStore {
  SecureSecretStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Хранилище в памяти: для тестов.
class InMemorySecretStore implements SecretStore {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}
