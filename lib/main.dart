import 'package:flutter/material.dart';

import 'screens/app_shell.dart';
import 'screens/login_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const ModuStockBootstrap());
}

class ModuStockBootstrap extends StatefulWidget {
  const ModuStockBootstrap({super.key});

  @override
  State<ModuStockBootstrap> createState() =>
      _ModuStockBootstrapState();
}

class _ModuStockBootstrapState
    extends State<ModuStockBootstrap> {
  final AppState state = AppState();

  @override
  void dispose() {
    state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: 'ModuStock',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: Builder(
          builder: (context) {
            return DefaultTextStyle(
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium!
                  .copyWith(
                    color: AppColors.text,
                  ),
              child: ListenableBuilder(
                listenable: state,
                builder: (context, child) {
                  return AnimatedSwitcher(
                    duration:
                        const Duration(milliseconds: 250),
                    child: state.isLoggedIn
                        ? const AppShell(
                            key: ValueKey('shell'),
                          )
                        : const LoginScreen(
                            key: ValueKey('login'),
                          ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}