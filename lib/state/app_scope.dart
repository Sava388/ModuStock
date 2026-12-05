import 'package:flutter/widgets.dart';

import 'app_controller.dart';

/// Раздаёт AppController экранам. Виджет, вызвавший [of], перестраивается
/// при каждом изменении данных, сессии, настроек и фильтров.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope не найден в дереве виджетов');
    return scope!.notifier!;
  }
}
