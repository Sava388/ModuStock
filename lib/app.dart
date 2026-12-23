import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/app_settings.dart';
import 'screens/main_shell.dart';
import 'screens/role_select_screen.dart';
import 'state/app_controller.dart';
import 'state/app_scope.dart';
import 'theme/modustock_theme.dart';

ThemeMode _modeOf(ThemePreference theme) => switch (theme) {
      ThemePreference.system => ThemeMode.system,
      ThemePreference.light => ThemeMode.light,
      ThemePreference.dark => ThemeMode.dark,
    };

/// Корневой виджет: раздаёт AppController и выбирает тему.
class ModuStockApp extends StatelessWidget {
  const ModuStockApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AppScope(controller: controller, child: const _AppRoot());
  }
}

class _AppRoot extends StatelessWidget {
  const _AppRoot();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return MaterialApp(
      title: 'ModuStock',
      debugShowCheckedModeBanner: false,
      theme: ModuStockTheme.light,
      darkTheme: ModuStockTheme.dark,
      themeMode: _modeOf(app.settings.settings.theme),
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const _Gate(),
    );
  }
}

/// Вход или основной экран — в зависимости от того, выбрана ли роль.
class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return app.session.isLoggedIn
        ? const MainShell()
        : const RoleSelectScreen();
  }
}
