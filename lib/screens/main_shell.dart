import 'dart:async';

import 'package:flutter/material.dart';

import '../data/app_settings.dart';
import '../models/role.dart';
import '../models/stock_status.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_tokens.dart';
import '../theme/status_style.dart';
import '../utils/format.dart';
import '../widgets/role_badge.dart';
import 'about_project.dart';
import 'admin_settings_screen.dart';
import 'events_history_screen.dart';
import 'purchase_screen.dart';
import 'stock_screen.dart';
import 'trials_screen.dart';

enum _MenuAction { themeSystem, themeLight, themeDark, about, switchRole }

class _Tab {
  const _Tab({
    required this.title,
    required this.icon,
    required this.selectedIcon,
    required this.builder,
  });

  final String title;
  final IconData icon;
  final IconData selectedIcon;
  final WidgetBuilder builder;
}

/// Каркас с нижней навигацией. Вкладки зависят от роли.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  List<_Tab> _tabs(AppController app) {
    final permissions = app.permissions;
    return [
      _Tab(
        title: 'Остатки',
        icon: Icons.inventory_2_outlined,
        selectedIcon: Icons.inventory_2,
        builder: (_) => const StockScreen(),
      ),
      if (permissions != null && permissions.canViewPurchase)
        _Tab(
          title: 'Закупка',
          icon: Icons.shopping_cart_outlined,
          selectedIcon: Icons.shopping_cart,
          builder: (_) => const PurchaseScreen(),
        ),
      _Tab(
        title: 'История',
        icon: Icons.history,
        selectedIcon: Icons.history,
        builder: (_) => const EventsHistoryScreen(),
      ),
      if (permissions != null && permissions.canCalibrate)
        _Tab(
          title: 'Испытания',
          icon: Icons.science_outlined,
          selectedIcon: Icons.science,
          builder: (_) => const TrialsScreen(),
        ),
      if (permissions != null && permissions.canEditServerSettings)
        _Tab(
          title: 'Настройки',
          icon: Icons.settings_outlined,
          selectedIcon: Icons.settings,
          builder: (_) => const AdminSettingsScreen(),
        ),
    ];
  }

  void _setTheme(AppController app, ThemePreference theme) {
    unawaited(app.settings.update(app.settings.settings.copyWith(theme: theme)));
  }

  void _onMenu(_MenuAction action, AppController app) {
    switch (action) {
      case _MenuAction.themeSystem:
        _setTheme(app, ThemePreference.system);
      case _MenuAction.themeLight:
        _setTheme(app, ThemePreference.light);
      case _MenuAction.themeDark:
        _setTheme(app, ThemePreference.dark);
      case _MenuAction.about:
        unawaited(showAboutProject(context));
      case _MenuAction.switchRole:
        app.session.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final role = app.role;
    if (role == null) return const SizedBox.shrink();
    final tabs = _tabs(app);
    final index = _index >= tabs.length ? 0 : _index;
    return Scaffold(
      appBar: AppBar(
        title: Text(tabs[index].title),
        actions: [
          PopupMenuButton<_MenuAction>(
            tooltip: 'Меню',
            onSelected: (action) => _onMenu(action, app),
            itemBuilder: (context) => const [
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.themeSystem,
                child: Text('Тема: как в системе'),
              ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.themeLight,
                child: Text('Тема: светлая'),
              ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.themeDark,
                child: Text('Тема: тёмная'),
              ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.about,
                child: Text('О проекте'),
              ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.switchRole,
                child: Text('Сменить роль'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          _InfoStrip(role: role, demo: app.isDemo),
          if (app.data.isOffline) _OfflineBanner(app: app),
          Expanded(
            child: IndexedStack(
              index: index,
              children: [for (final tab in tabs) tab.builder(context)],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          for (final tab in tabs)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selectedIcon),
              label: tab.title,
            ),
        ],
      ),
    );
  }
}

class _InfoStrip extends StatelessWidget {
  const _InfoStrip({required this.role, required this.demo});

  final Role role;
  final bool demo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            RoleBadge(role: role),
            if (demo)
              Text(
                'Демо-режим: данные демонстрационные',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    final style = statusStyleOf(
      StockStatus.offline,
      Theme.of(context).brightness,
    );
    final updated = app.data.lastUpdatedAt;
    final ago =
        updated == null ? '' : ' Обновлено ${formatAgo(updated, app.now())}.';
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: style.background,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Icon(Icons.wifi_off, color: style.foreground),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Нет связи с сервером. Показаны последние данные.$ago',
                style: TextStyle(
                  color: style.foreground,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
