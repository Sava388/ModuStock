import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/app.dart';
import 'package:modustock/data/app_settings.dart';
import 'package:modustock/data/pin_store.dart';
import 'package:modustock/data/secret_store.dart';
import 'package:modustock/state/app_controller.dart';
import 'package:modustock/state/session_controller.dart';
import 'package:modustock/state/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppController> _buildController() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final secrets = InMemorySecretStore();
  final pins = PinStore(secrets);
  await pins.ensureDefaults();
  return AppController(
    settings: SettingsController(store: SettingsStore(prefs), secrets: secrets),
    session: SessionController(pins: pins),
    pins: pins,
  );
}

Future<AppController> _launch(WidgetTester tester) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final controller = (await tester.runAsync(_buildController))!;
  await tester.pumpWidget(ModuStockApp(controller: controller));
  await tester.pump();
  return controller;
}

Future<void> _finish(WidgetTester tester, AppController controller) async {
  await tester.pumpWidget(const SizedBox.shrink());
  controller.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('вход сотрудника по PIN на ширине 320', (tester) async {
    final controller = await _launch(tester);

    expect(find.text('Выберите роль'), findsOneWidget);
    expect(find.text('Сотрудник'), findsOneWidget);
    expect(find.text('Закупщик'), findsOneWidget);
    expect(find.text('Администратор'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '1111');
    await tester.ensureVisible(find.text('Войти'));
    await tester.tap(find.text('Войти'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(controller.session.role?.json, 'employee');
    expect(find.text('История'), findsWidgets);
    expect(find.text('Закупка'), findsNothing);
    expect(find.text('Настройки'), findsNothing);
    expect(tester.takeException(), isNull);

    await _finish(tester, controller);
  });

  testWidgets('неверный PIN показывает ошибку и не вуступает', (tester) async {
    final controller = await _launch(tester);

    await tester.enterText(find.byType(TextField), '0000');
    await tester.ensureVisible(find.text('Войти'));
    await tester.tap(find.text('Войти'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Неверный PIN'), findsOneWidget);
    expect(controller.session.isLoggedIn, isFalse);
    expect(tester.takeException(), isNull);

    await _finish(tester, controller);
  });
}
