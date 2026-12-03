import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'history_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
        Card(child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: CircleAvatar(backgroundColor: AppColors.greenDark, child: Text(state.userName.isEmpty ? '?' : state.userName[0], style: const TextStyle(color: AppColors.green))),
          title: Text(state.userName, style: Theme.of(context).textTheme.titleMedium),
          subtitle: Text(_roleLabel(state.role)),
        )),
        const SizedBox(height: 20),
        Text('Приложение', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        Card(child: Column(children: [
          SwitchListTile(value: state.notificationsEnabled, onChanged: state.setNotificationsEnabled, secondary: const Icon(Icons.notifications_outlined), title: const Text('Уведомления'), subtitle: const Text('Предупреждать о низких остатках')),
          const Divider(height: 1),
          SwitchListTile(value: state.simulateSensor, onChanged: state.setSimulateSensor, secondary: const Icon(Icons.sensors), title: const Text('Демо-датчик ESP32'), subtitle: const Text('Автоматически меняет вес каждые 18 секунд')),
          const Divider(height: 1),
          const ListTile(leading: Icon(Icons.dark_mode_outlined), title: Text('Тема'), trailing: Text('Тёмная', style: TextStyle(color: AppColors.muted))),
          const Divider(height: 1),
          const ListTile(leading: Icon(Icons.language), title: Text('Язык'), trailing: Text('Русский', style: TextStyle(color: AppColors.muted))),
        ])),
        const SizedBox(height: 20),
        Text('Данные', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        Card(child: Column(children: [
          ListTile(leading: const Icon(Icons.history), title: const Text('Полная история'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen()))),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.file_download_outlined), title: const Text('Экспорт CSV'), subtitle: const Text('Демо-функция'), onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Подключите файловое хранилище для экспорта CSV')))),
        ])),
        const SizedBox(height: 20),
        OutlinedButton.icon(onPressed: state.logout, icon: const Icon(Icons.logout), label: const Text('Выйти из профиля')),
        const SizedBox(height: 14),
        const Text('ModuStock MVP · локальные демонстрационные данные', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 12)),
      ]),
    );
  }

  String _roleLabel(UserRole role) => switch (role) {
    UserRole.employee => 'Сотрудник', UserRole.master => 'Мастер', UserRole.manager => 'Руководитель',
  };
}
