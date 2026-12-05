import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/app_settings.dart';
import 'data/pin_store.dart';
import 'data/secret_store.dart';
import 'state/app_controller.dart';
import 'state/session_controller.dart';
import 'state/settings_controller.dart';

/// Открывает защищённое хранилище. Если оно недоступно (например, на некоторых
/// эмуляторах), демо всё равно запускается: PIN и ключ API тогда хранятся
/// только в памяти и пропадают при перезапуске.
Future<SecretStore> _openSecrets() async {
  final secure = SecureSecretStore();
  try {
    await PinStore(secure).ensureDefaults();
    return secure;
  } on Exception catch (e) {
    debugPrint('Защищённое хранилище недоступно, используется память: $e');
    final fallback = InMemorySecretStore();
    await PinStore(fallback).ensureDefaults();
    return fallback;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final secrets = await _openSecrets();
  final pins = PinStore(secrets);
  final controller = AppController(
    settings: SettingsController(
      store: SettingsStore(prefs),
      secrets: secrets,
    ),
    session: SessionController(pins: pins),
    pins: pins,
  );
  runApp(ModuStockApp(controller: controller));
}
