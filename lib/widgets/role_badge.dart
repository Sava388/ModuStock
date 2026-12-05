import 'package:flutter/material.dart';

import '../models/role.dart';
import '../theme/app_tokens.dart';
import '../theme/brand_colors.dart';

/// Плашка «Режим: Сотрудник» с цветом роли.
class RoleBadge extends StatelessWidget {
  const RoleBadge({super.key, required this.role});

  final Role role;

  static (Color, Color) _colors(Role role) => switch (role) {
        Role.employee => (BrandColors.teal, BrandColors.dark),
        Role.purchaser => (BrandColors.blue, Colors.white),
        Role.admin => (BrandColors.purple, Colors.white),
      };

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = _colors(role);
    return Semantics(
      label: role.modeLabel,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.badge_outlined, size: 18, color: foreground),
            const SizedBox(width: AppSpacing.xs),
            Text(
              role.modeLabel,
              style: TextStyle(
                color: foreground,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
