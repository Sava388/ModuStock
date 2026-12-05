import 'package:flutter/material.dart';

import '../models/stock_status.dart';

/// Подпись, значок и цвета статуса. Статус всегда показывается текстом и
/// значком, а не только цветом.
class StatusStyle {
  const StatusStyle({
    required this.label,
    required this.icon,
    required this.foreground,
    required this.background,
  });

  final String label;
  final IconData icon;
  final Color foreground;
  final Color background;
}

StatusStyle statusStyleOf(StockStatus status, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return switch (status) {
    StockStatus.normal => StatusStyle(
        label: 'Норма',
        icon: Icons.check_circle_outline,
        foreground: dark ? const Color(0xFF8FE3A6) : const Color(0xFF0F6B2E),
        background: dark ? const Color(0xFF1C3A2A) : const Color(0xFFDDF3E4),
      ),
    StockStatus.low => StatusStyle(
        label: 'Мало',
        icon: Icons.warning_amber_rounded,
        foreground: dark ? const Color(0xFFFFC76B) : const Color(0xFF8A4B00),
        background: dark ? const Color(0xFF4A3410) : const Color(0xFFFFE9CC),
      ),
    StockStatus.empty => StatusStyle(
        label: 'Пусто',
        icon: Icons.error_outline,
        foreground: dark ? const Color(0xFFFFA8A0) : const Color(0xFFB3261E),
        background: dark ? const Color(0xFF4A1D1A) : const Color(0xFFFDE0DD),
      ),
    StockStatus.offline => StatusStyle(
        label: 'Нет связи',
        icon: Icons.wifi_off,
        foreground: dark ? const Color(0xFFC8CEDA) : const Color(0xFF4A5568),
        background: dark ? const Color(0xFF3A3F4B) : const Color(0xFFE5E8EE),
      ),
  };
}
