import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameController = TextEditingController(text: 'Иванов И.');
  UserRole _role = UserRole.master;

  @override
  void dispose() { _nameController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Align(alignment: Alignment.centerLeft, child: AppLogo()),
                const SizedBox(height: 52),
                Text('Материалы под контролем', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 10),
                const Text(
                  'Умные ячейки сами считают остатки. Вам остаётся только проверить статус и вовремя заказать нужное.',
                  style: TextStyle(color: AppColors.muted, fontSize: 16),
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _nameController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(labelText: 'Имя или код сотрудника', prefixIcon: Icon(Icons.person_outline)),
                  onSubmitted: (_) => _login(),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<UserRole>(
                  initialValue: _role,
                  decoration: const InputDecoration(labelText: 'Роль', prefixIcon: Icon(Icons.badge_outlined)),
                  items: const [
                    DropdownMenuItem(value: UserRole.employee, child: Text('Сотрудник')),
                    DropdownMenuItem(value: UserRole.master, child: Text('Мастер')),
                    DropdownMenuItem(value: UserRole.manager, child: Text('Руководитель')),
                  ],
                  onChanged: (value) => setState(() => _role = value ?? UserRole.master),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(onPressed: _login, icon: const Icon(Icons.arrow_forward), label: const Text('Войти в ModuStock')),
                const SizedBox(height: 18),
                const Row(children: [
                  Icon(Icons.offline_bolt_outlined, size: 17, color: AppColors.green),
                  SizedBox(width: 8),
                  Expanded(child: Text('MVP-режим: вход без пароля, данные демонстрационные', style: TextStyle(color: AppColors.muted, fontSize: 12))),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  void _login() => AppScope.of(context).login(_nameController.text, _role);
}
