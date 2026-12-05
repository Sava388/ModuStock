import '../models/role.dart';
import 'data_exceptions.dart';
import 'secret_store.dart';

/// ВНИМАНИЕ: демонстрационные PIN-коды. Они нужны, чтобы приложение можно
/// было показать без настройки, и это учебная защита, а не полноценная
/// безопасность. Для реального использования PIN нужно сменить.
String demoPinFor(Role role) => switch (role) {
      Role.employee => '1111',
      Role.purchaser => '2222',
      Role.admin => '3333',
    };

/// PIN-коды ролей в защищённом хранилище.
class PinStore {
  PinStore(this._secrets);

  final SecretStore _secrets;

  static const int pinLength = 4;

  String _key(Role role) => '${SecretKeys.pinPrefix}${role.json}';

  /// Записывает демо-PIN для ролей, у которых PIN ещё не задан.
  Future<void> ensureDefaults() async {
    for (final role in Role.values) {
      final saved = await _secrets.read(_key(role));
      if (saved == null) {
        await _secrets.write(_key(role), demoPinFor(role));
      }
    }
  }

  Future<bool> verify(Role role, String pin) async {
    final saved = await _secrets.read(_key(role));
    return saved != null && saved == pin.trim();
  }

  /// Используется ли ещё демо-PIN (для подсказки на экране входа).
  Future<bool> isDefault(Role role) async {
    final saved = await _secrets.read(_key(role));
    return saved == demoPinFor(role);
  }

  Future<void> setPin(Role role, String pin) async {
    final text = pin.trim();
    final valid = text.length == pinLength &&
        text.codeUnits.every((unit) => unit >= 48 && unit <= 57);
    if (!valid) {
      throw const ValidationException('PIN должен состоять из 4 цифр');
    }
    await _secrets.write(_key(role), text);
  }
}
