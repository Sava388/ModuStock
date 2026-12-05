import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../utils/format.dart';

/// Диалог «О проекте».
Future<void> showAboutProject(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('О проекте'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ModuStock: умные ячейки для учёта мелких расходных материалов. '
              'Количество деталей вычисляется из массы лотка.',
            ),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Бета-версия: данные демонстрационные. Точность подсчёта для очень '
              'лёгких деталей не проверена испытаниями.',
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Версия $appVersion'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Закрыть'),
        ),
      ],
    ),
  );
}
