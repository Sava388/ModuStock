import 'package:shared_preferences/shared_preferences.dart';

import '../utils/calculations.dart';

/// Выбор темы оформления.
enum ThemePreference { system, light, dark }

/// Настройки приложения (хранятся в shared_preferences).
///
/// Ключ API и PIN-коды здесь не хранятся: для них есть SecretStore.
class AppSettings {
  const AppSettings({
    this.demoMode = true,
    this.serverUrl = '',
    this.refreshIntervalSec = defaultRefreshIntervalSec,
    this.purchaseMultiplier = defaultPurchaseMultiplier,
    this.theme = ThemePreference.system,
  });

  static const int defaultRefreshIntervalSec = 5;
  static const int minRefreshIntervalSec = 2;
  static const int maxRefreshIntervalSec = 60;
  static const double minPurchaseMultiplier = 1.0;
  static const double maxPurchaseMultiplier = 10.0;

  /// Демо-режим: приложение работает на тестовых данных без сервера.
  final bool demoMode;
  final String serverUrl;
  final int refreshIntervalSec;

  /// Множитель рекомендуемого пополнения: до k × минимальный запас.
  final double purchaseMultiplier;
  final ThemePreference theme;

  Duration get refreshInterval => Duration(seconds: refreshIntervalSec);

  AppSettings copyWith({
    bool? demoMode,
    String? serverUrl,
    int? refreshIntervalSec,
    double? purchaseMultiplier,
    ThemePreference? theme,
  }) {
    return AppSettings(
      demoMode: demoMode ?? this.demoMode,
      serverUrl: serverUrl ?? this.serverUrl,
      refreshIntervalSec: refreshIntervalSec ?? this.refreshIntervalSec,
      purchaseMultiplier: purchaseMultiplier ?? this.purchaseMultiplier,
      theme: theme ?? this.theme,
    );
  }

  /// Приводит значения к допустимым границам.
  AppSettings sanitized() {
    final multiplier = purchaseMultiplier.isFinite
        ? purchaseMultiplier
            .clamp(minPurchaseMultiplier, maxPurchaseMultiplier)
            .toDouble()
        : defaultPurchaseMultiplier;
    return AppSettings(
      demoMode: demoMode,
      serverUrl: serverUrl.trim(),
      refreshIntervalSec: refreshIntervalSec
          .clamp(minRefreshIntervalSec, maxRefreshIntervalSec)
          .toInt(),
      purchaseMultiplier: multiplier,
      theme: theme,
    );
  }
}

/// Чтение и запись настроек в shared_preferences.
class SettingsStore {
  SettingsStore(this._prefs);

  final SharedPreferences _prefs;

  static const String keyDemoMode = 'settings.demo_mode';
  static const String keyServerUrl = 'settings.server_url';
  static const String keyRefreshInterval = 'settings.refresh_interval_sec';
  static const String keyPurchaseMultiplier = 'settings.purchase_multiplier';
  static const String keyTheme = 'settings.theme';

  AppSettings load() {
    final rawTheme = _prefs.getString(keyTheme);
    final theme = ThemePreference.values.firstWhere(
      (t) => t.name == rawTheme,
      orElse: () => ThemePreference.system,
    );
    return AppSettings(
      demoMode: _prefs.getBool(keyDemoMode) ?? true,
      serverUrl: _prefs.getString(keyServerUrl) ?? '',
      refreshIntervalSec: _prefs.getInt(keyRefreshInterval) ??
          AppSettings.defaultRefreshIntervalSec,
      purchaseMultiplier:
          _prefs.getDouble(keyPurchaseMultiplier) ?? defaultPurchaseMultiplier,
      theme: theme,
    ).sanitized();
  }

  Future<void> save(AppSettings settings) async {
    final value = settings.sanitized();
    await _prefs.setBool(keyDemoMode, value.demoMode);
    await _prefs.setString(keyServerUrl, value.serverUrl);
    await _prefs.setInt(keyRefreshInterval, value.refreshIntervalSec);
    await _prefs.setDouble(keyPurchaseMultiplier, value.purchaseMultiplier);
    await _prefs.setString(keyTheme, value.theme.name);
  }
}
