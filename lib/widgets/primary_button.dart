import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Основная кнопка: высота не меньше 48, необязательный значок и индикатор
/// выполнения.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final iconData = icon;
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (iconData != null)
            Icon(iconData, size: 20),
          if (busy || iconData != null) const SizedBox(width: AppSpacing.sm),
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}
