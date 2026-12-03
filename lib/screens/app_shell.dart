import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'cells_screen.dart';
import 'equipment_screen.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'purchases_screen.dart';
import 'settings_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  static const _screens = [
    HomeScreen(), CellsScreen(), NotificationsScreen(), PurchasesScreen(), EquipmentScreen(), SettingsScreen(),
  ];

  void openTab(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final destinations = [
      const NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Главная')),
      const NavigationRailDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: Text('Ячейки')),
      NavigationRailDestination(
        icon: Badge(isLabelVisible: state.unreadNotifications > 0, label: Text('${state.unreadNotifications}'), child: const Icon(Icons.notifications_outlined)),
        selectedIcon: const Icon(Icons.notifications), label: const Text('Уведомления'),
      ),
      const NavigationRailDestination(icon: Icon(Icons.shopping_cart_outlined), selectedIcon: Icon(Icons.shopping_cart), label: Text('Закупки')),
      const NavigationRailDestination(icon: Icon(Icons.precision_manufacturing_outlined), selectedIcon: Icon(Icons.precision_manufacturing), label: Text('Техника')),
      const NavigationRailDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: Text('Настройки')),
    ];

    if (wide) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: openTab,
            extended: MediaQuery.sizeOf(context).width >= 1180,
            backgroundColor: AppColors.surface,
            groupAlignment: -0.75,
            destinations: destinations,
          ),
          const VerticalDivider(width: 1),
          Expanded(child: IndexedStack(index: _index, children: _screens.map((s) => TabContext(onOpenTab: openTab, child: s)).toList())),
        ]),
      );
    }

    final navDestinations = [
      const NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Главная'),
      const NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Ячейки'),
      NavigationDestination(
        icon: Badge(isLabelVisible: state.unreadNotifications > 0, label: Text('${state.unreadNotifications}'), child: const Icon(Icons.notifications_outlined)),
        selectedIcon: const Icon(Icons.notifications), label: 'События',
      ),
      const NavigationDestination(icon: Icon(Icons.shopping_cart_outlined), selectedIcon: Icon(Icons.shopping_cart), label: 'Закупки'),
      const NavigationDestination(icon: Icon(Icons.more_horiz), label: 'Ещё'),
    ];
    final mobileIndex = _index <= 3 ? _index : 4;

    return Scaffold(
      body: IndexedStack(index: _index, children: _screens.map((s) => TabContext(onOpenTab: openTab, child: s)).toList()),
      bottomNavigationBar: NavigationBar(
        selectedIndex: mobileIndex,
        destinations: navDestinations,
        onDestinationSelected: (value) {
          if (value < 4) { openTab(value); } else { _showMore(context); }
        },
      ),
    );
  }

  void _showMore(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(leading: const Icon(Icons.precision_manufacturing_outlined), title: const Text('Оборудование'), onTap: () { Navigator.pop(context); openTab(4); }),
            ListTile(leading: const Icon(Icons.settings_outlined), title: const Text('Настройки'), onTap: () { Navigator.pop(context); openTab(5); }),
          ]),
        ),
      ),
    );
  }
}

class TabContext extends InheritedWidget {
  const TabContext({super.key, required this.onOpenTab, required super.child});
  final ValueChanged<int> onOpenTab;
  static TabContext of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<TabContext>()!;
  @override
  bool updateShouldNotify(TabContext oldWidget) => onOpenTab != oldWidget.onOpenTab;
}
