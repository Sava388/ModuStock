import 'dart:async';

import 'package:flutter/material.dart';

import '../data/app_settings.dart';
import '../state/app_scope.dart';
import '../theme/app_tokens.dart';
import '../utils/error_message.dart';
import '../utils/format.dart';
import '../utils/server_url.dart';
import '../widgets/primary_button.dart';
import '../widgets/section_header.dart';
import '../widgets/surface_card.dart';

/// «Настройки» (только администратор): режим демо или сервер, адрес,
/// ключ API, интервал опроса, множитель закупки и тема.
class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  final TextEditingController _url = TextEditingController();
  final TextEditingController _key = TextEditingController();
  bool _initialized = false;
  late bool _demo;
  late int _interval;
  late double _multiplier;
  bool _hasKey = false;
  bool _busy = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final app = AppScope.of(context);
    final settings = app.settings.settings;
    _demo = settings.demoMode;
    _url.text = settings.serverUrl;
    _interval = settings.refreshIntervalSec;
    _multiplier = settings.purchaseMultiplier;
    unawaited(_loadKeyState());
  }

  @override
  void dispose() {
    _url.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _loadKeyState() async {
    final saved = await AppScope.of(context).settings.readApiKey();
    if (!mounted) return;
    setState(() => _hasKey = saved != null && saved.isNotEmpty);
  }

  Future<void> _deleteKey() async {
    await AppScope.of(context).settings.saveApiKey('');
    await _loadKeyState();
  }

  Future<void> _save() async {
    final app = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!_demo) {
      final check = validateServerUrl(_url.text);
      if (!check.isValid) {
        setState(() => _error = check.error);
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final next = app.settings.settings.copyWith(
        demoMode: _demo,
        serverUrl: _url.text.trim(),
        refreshIntervalSec: _interval,
        purchaseMultiplier: _multiplier,
      );
      if (_key.text.trim().isNotEmpty) {
        await app.settings.saveApiKey(_key.text);
      }
      await app.settings.update(next);
      _key.clear();
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Настройки сохранены')),
      );
      unawaited(_loadKeyState());
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = userMessage(e);
      });
    }
  }

  String _themeLabel(ThemePreference theme) => switch (theme) {
        ThemePreference.system => 'Как в системе',
        ThemePreference.light => 'Светлая',
        ThemePreference.dark => 'Тёмная',
      };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    final variant = theme.colorScheme.onSurfaceVariant;
    final error = _error;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const SectionHeader('Источник данных'),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Демо-режим'),
                subtitle: const Text('Тестовые данные без сервера'),
                value: _demo,
                onChanged: (value) => setState(() => _demo = value),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _url,
                enabled: !_demo,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Адрес сервера',
                  hintText: 'http://192.168.0.100:8000',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _key,
                enabled: !_demo,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Ключ API',
                  helperText: _hasKey
                      ? 'Ключ сохранён. Оставьте поле пустым, чтобы не менять'
                      : 'Ключ не задан',
                  helperMaxLines: 2,
                ),
              ),
              if (_hasKey)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => unawaited(_deleteKey()),
                    child: const Text('Удалить ключ'),
                  ),
                ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 18,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          error,
                          style: TextStyle(
                            color: theme.colorScheme.error,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SectionHeader('Обновление и закупка'),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Интервал опроса: $_interval с',
                style: theme.textTheme.titleSmall,
              ),
              Slider(
                min: AppSettings.minRefreshIntervalSec.toDouble(),
                max: AppSettings.maxRefreshIntervalSec.toDouble(),
                divisions: AppSettings.maxRefreshIntervalSec -
                    AppSettings.minRefreshIntervalSec,
                value: _interval.toDouble(),
                label: '$_interval с',
                onChanged: (value) => setState(() => _interval = value.round()),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Множитель закупки: ${formatNumber(_multiplier)}',
                style: theme.textTheme.titleSmall,
              ),
              Slider(
                min: AppSettings.minPurchaseMultiplier,
                max: AppSettings.maxPurchaseMultiplier,
                divisions: 18,
                value: _multiplier,
                label: formatNumber(_multiplier),
                onChanged: (value) => setState(() => _multiplier = value),
              ),
              Text(
                'Рекомендуемое количество = множитель × минимальный запас минус текущее.',
                style: theme.textTheme.bodySmall?.copyWith(color: variant),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: 'Сохранить',
          icon: Icons.save_outlined,
          busy: _busy,
          onPressed: _save,
        ),
        const SectionHeader('Тема'),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final option in ThemePreference.values)
              ChoiceChip(
                label: Text(_themeLabel(option)),
                selected: app.settings.settings.theme == option,
                onSelected: (_) => unawaited(
                  app.settings.update(
                    app.settings.settings.copyWith(theme: option),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'PIN-коды хранятся на устройстве. Это учебная защита, не безопасность.',
          style: theme.textTheme.bodySmall?.copyWith(color: variant),
        ),
      ],
    );
  }
}
