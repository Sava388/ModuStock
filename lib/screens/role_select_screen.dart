import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/pin_store.dart';
import '../models/role.dart';
import '../state/app_scope.dart';
import '../state/session_controller.dart';
import '../theme/app_tokens.dart';
import '../widgets/primary_button.dart';
import '../widgets/surface_card.dart';

/// Вход: выбор роли и PIN.
class RoleSelectScreen extends StatefulWidget {
  const RoleSelectScreen({super.key});

  @override
  State<RoleSelectScreen> createState() => _RoleSelectScreenState();
}

class _RoleSelectScreenState extends State<RoleSelectScreen> {
  final TextEditingController _pin = TextEditingController();
  Role _role = Role.employee;
  String? _error;
  bool _busy = false;
  Future<bool>? _isDefault;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isDefault ??= AppScope.of(context).pins.isDefault(_role);
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  void _select(Role role) {
    setState(() {
      _role = role;
      _error = null;
      _pin.clear();
      _isDefault = AppScope.of(context).pins.isDefault(role);
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_pin.text.length != PinStore.pinLength) {
      setState(() => _error = 'Введите 4 цифры');
      return;
    }
    final app = AppScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await app.session.login(_role, _pin.text);
    if (!mounted) return;
    switch (result) {
      case LoginResult.success:
        break;
      case LoginResult.wrongPin:
        setState(() {
          _busy = false;
          _error = 'Неверный PIN';
        });
      case LoginResult.locked:
        final left = app.session.lockRemaining();
        final seconds = left == null ? 30 : left.inSeconds + 1;
        setState(() {
          _busy = false;
          _error = 'Слишком много попыток. Подождите $seconds с';
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final variant = theme.colorScheme.onSurfaceVariant;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'ModuStock',
                    style: theme.textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Умные ячейки: количество деталей считается по весу',
                    style: theme.textTheme.bodyMedium?.copyWith(color: variant),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Semantics(
                    header: true,
                    child: Text(
                      'Выберите роль',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final role in Role.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _RoleTile(
                        role: role,
                        selected: role == _role,
                        onTap: () => _select(role),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _pin,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: PinStore.pinLength,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'PIN (4 цифры)',
                      errorText: _error,
                      counterText: '',
                    ),
                  ),
                  FutureBuilder<bool>(
                    future: _isDefault,
                    builder: (context, snapshot) {
                      if (snapshot.data != true) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: Text(
                          'Демо-PIN этой роли: ${demoPinFor(_role)}. '
                          'Это учебная защита, не безопасность.',
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: variant),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    label: 'Войти',
                    icon: Icons.login,
                    busy: _busy,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Бета-версия. Данные демонстрационные.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: variant),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleTile extends StatelessWidget {
  const _RoleTile({
    required this.role,
    required this.selected,
    required this.onTap,
  });

  final Role role;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      onTap: onTap,
      excludeSemantics: true,
      label: '${role.label}. ${role.description}',
      child: SurfaceCard(
        onTap: onTap,
        highlighted: selected,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(role.label, style: theme.textTheme.titleMedium),
                  Text(
                    role.description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
