import 'package:flutter/foundation.dart';

import '../data/pin_store.dart';
import '../models/permissions.dart';
import '../models/role.dart';
import '../utils/clock.dart';

/// Результат попытки входа.
enum LoginResult { success, wrongPin, locked }

/// Текущая роль и вход по PIN. После [maxAttempts] неверных попыток вход
/// блокируется на [lockDuration].
class SessionController extends ChangeNotifier {
  SessionController({
    required PinStore pins,
    Clock? clock,
    this.maxAttempts = 5,
    this.lockDuration = const Duration(seconds: 30),
  })  : _pins = pins,
        _clock = clock ?? DateTime.now;

  final PinStore _pins;
  final Clock _clock;
  final int maxAttempts;
  final Duration lockDuration;

  Role? _role;
  int _failedAttempts = 0;
  DateTime? _lockedUntil;

  Role? get role => _role;

  bool get isLoggedIn => _role != null;

  Permissions? get permissions {
    final current = _role;
    return current == null ? null : Permissions.forRole(current);
  }

  /// Сколько осталось до конца блокировки; null, если вход не заблокирован.
  Duration? lockRemaining() {
    final until = _lockedUntil;
    if (until == null) return null;
    final left = until.difference(_clock());
    return left > Duration.zero ? left : null;
  }

  Future<LoginResult> login(Role role, String pin) async {
    if (lockRemaining() != null) return LoginResult.locked;
    final ok = await _pins.verify(role, pin);
    if (ok) {
      _failedAttempts = 0;
      _lockedUntil = null;
      _role = role;
      notifyListeners();
      return LoginResult.success;
    }
    _failedAttempts += 1;
    if (_failedAttempts >= maxAttempts) {
      _failedAttempts = 0;
      _lockedUntil = _clock().add(lockDuration);
      return LoginResult.locked;
    }
    return LoginResult.wrongPin;
  }

  void logout() {
    if (_role == null) return;
    _role = null;
    notifyListeners();
  }
}
