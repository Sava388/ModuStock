# Аудит импортов — промежуточный результат

Ветка: feature/ideal-app. Файлы пока не удалены.
Проверены main.dart, app.dart, screens/app_shell.dart, screens/login_screen.dart
и перечень файлов test/. Полный транзитивный граф и содержимое всех тестов
ещё не проверены. Отсутствие прямого импорта не доказывает неиспользование.

| Файл | Проверенная связь | Решение |
| --- | --- | --- |
| lib/main.dart | Импортирует app.dart и создаёт ModuStockApp | Оставить |
| lib/app.dart | Импортирует main_shell.dart, role_select_screen.dart и новую тему | Оставить |
| lib/screens/main_shell.dart | Импортирован app.dart | Оставить |
| lib/screens/role_select_screen.dart | Импортирован app.dart | Оставить |
| lib/screens/app_shell.dart | Не импортирован напрямую main.dart или app.dart; содержит старую навигацию | Проверить входящие импорты во всём проекте |
| lib/screens/home_screen.dart | Импортирован старым app_shell.dart | Не удалять отдельно до проверки группы |
| lib/screens/cells_screen.dart | Импортирован старым app_shell.dart | Не удалять отдельно до проверки группы |
| lib/screens/notifications_screen.dart | Импортирован старым app_shell.dart | Не удалять отдельно до проверки группы |
| lib/screens/purchases_screen.dart | Импортирован старым app_shell.dart | Не удалять отдельно до проверки группы |
| lib/screens/equipment_screen.dart | Импортирован старым app_shell.dart | Оставить до решения о скрытом экране |
| lib/screens/settings_screen.dart | Импортирован старым app_shell.dart | Не удалять отдельно до проверки группы |
| lib/screens/login_screen.dart | Использует старые модели, состояние, тему и общие виджеты | Проверить входящие импорты |
| lib/models/models.dart | Импортирован старым login_screen.dart | Проверить весь граф и тесты |
| lib/state/app_state.dart | Импортирован старой оболочкой и старым входом | Проверить весь граф и тесты |
| lib/theme/app_theme.dart | Импортирован старой оболочкой и старым входом | Проверить весь граф и тесты |
| lib/widgets/common_widgets.dart | Импортирован старым login_screen.dart | Проверить весь граф и тесты |

## Следующие проверки

- Просмотреть импорты всех Dart-файлов lib/ и test/, включая export и part.
- Проверить остальные кандидаты: cell_detail_screen.dart, history_screen.dart,
  calibration_screen.dart, new_cell_screen.dart, data/demo_data.dart.
- Различать недостижимость от точки входа и отсутствие ссылок вообще.
- Удалять только после проверки тестовых зависимостей; сохранить нужные скрытые экраны.
- Указать окончательные решения и список удалений в PR.

## Проверки выполнения

Flutter analyze, Flutter test и Android не запускались ассистентом.
Результаты CI не получены. Этап 2 не завершён.
