import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/api_data_source.dart';
import '../data/app_settings.dart';
import '../data/authorized_data_source.dart';
import '../data/data_source.dart';
import '../data/demo_data_source.dart';
import '../data/pin_store.dart';
import '../data/unavailable_data_source.dart';
import '../models/permissions.dart';
import '../models/role.dart';
import '../utils/clock.dart';
import '../utils/server_url.dart';
import 'data_controller.dart';
import 'filter_controller.dart';
import 'session_controller.dart';
import 'settings_controller.dart';

/// Собирает приложение: настройки, сессия, источник данных и фильтры.
///
/// Источник данных пересоздаётся при смене режима, адреса сервера или
/// интервала обновления. Опрос идёт только после входа в роль.
class AppController extends ChangeNotifier {
  AppController({
    required this.settings,
    required this.session,
    required this.pins,
    Clock? clock,
    http.Client Function()? clientFactory,
  })  : _clock = clock ?? DateTime.now,
        _clientFactory = clientFactory {
    settings.addListener(_onSettingsChanged);
    session.addListener(_onSessionChanged);
    filters.addListener(_relay);
    _data = _buildData();
  }

  final SettingsController settings;
  final SessionController session;
  final PinStore pins;
  final FilterController filters = FilterController();
  final Clock _clock;
  final http.Client Function()? _clientFactory;

  late DataController _data;
  String _sourceKey = '';
  bool _disposed = false;

  DataController get data => _data;

  Role? get role => session.role;

  Permissions? get permissions => session.permissions;

  bool get isDemo => settings.settings.demoMode;

  DateTime now() => _clock();

  Role get _actor => session.role ?? Role.employee;

  // ------------------------------------------------------------ действия

  Future<void> markManual({
    required String cellId,
    required int delta,
    required String comment,
  }) async {
    await _data.run(
      () => _data.source.addManualMark(
        cellId: cellId,
        delta: delta,
        comment: comment,
        actor: _actor,
      ),
    );
  }

  Future<void> correctStock({
    required String cellId,
    required int newCount,
    required String comment,
  }) async {
    await _data.run(
      () => _data.source.applyAdminCorrection(
        cellId: cellId,
        newCount: newCount,
        comment: comment,
        actor: _actor,
      ),
    );
  }

  Future<void> calibrate({
    required String cellId,
    required double tareG,
    required double unitMassG,
  }) async {
    await _data.run(
      () => _data.source.calibrate(
        cellId: cellId,
        tareG: tareG,
        unitMassG: unitMassG,
        actor: _actor,
      ),
    );
  }

  Future<void> setMinStock(String cellId, int minStock) async {
    await _data.run(
      () => _data.source.setMinStock(cellId, minStock, actor: _actor),
    );
  }

  Future<void> setOrdered(String cellId, {required bool ordered}) async {
    await _data.run(
      () => _data.source.setOrdered(cellId, ordered: ordered, actor: _actor),
    );
  }

  // ------------------------------------------------------------ внутреннее

  String _keyOf(AppSettings s) =>
      '${s.demoMode}|${s.serverUrl}|${s.refreshIntervalSec}';

  DataSource _buildInner(AppSettings s) {
    if (s.demoMode) return DemoDataSource(clock: _clock);
    final check = validateServerUrl(s.serverUrl);
    final uri = check.uri;
    if (uri == null) {
      return UnavailableDataSource(check.error ?? 'Проверьте адрес сервера');
    }
    return ApiDataSource(
      baseUrl: uri.toString(),
      apiKeyProvider: settings.readApiKey,
      client: _clientFactory?.call(),
    );
  }

  DataController _buildData() {
    final s = settings.settings;
    _sourceKey = _keyOf(s);
    final controller = DataController(
      source: AuthorizedDataSource(
        inner: _buildInner(s),
        roleProvider: () => session.role,
      ),
      clock: _clock,
    );
    controller.addListener(_relay);
    return controller;
  }

  void _startData() {
    unawaited(_data.retry());
    _data.startPolling(settings.settings.refreshInterval);
  }

  void _onSettingsChanged() {
    if (_keyOf(settings.settings) != _sourceKey) {
      final old = _data;
      old.removeListener(_relay);
      old.dispose();
      _data = _buildData();
      if (session.isLoggedIn) _startData();
    }
    notifyListeners();
  }

  void _onSessionChanged() {
    if (session.isLoggedIn) {
      _startData();
    } else {
      _data.stopPolling();
    }
    notifyListeners();
  }

  void _relay() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    settings.removeListener(_onSettingsChanged);
    session.removeListener(_onSessionChanged);
    filters.removeListener(_relay);
    _data.removeListener(_relay);
    _data.dispose();
    filters.dispose();
    settings.dispose();
    session.dispose();
    super.dispose();
  }
}
