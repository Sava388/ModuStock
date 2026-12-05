import '../utils/json_enum.dart';

/// Роль пользователя. Права ролей описывает Permissions.
enum Role implements JsonEnum {
  employee('employee'),
  purchaser('purchaser'),
  admin('admin');

  const Role(this.json);

  @override
  final String json;
}

/// Подписи ролей для интерфейса.
extension RoleLabel on Role {
  String get label => switch (this) {
        Role.employee => 'Сотрудник',
        Role.purchaser => 'Закупщик',
        Role.admin => 'Администратор',
      };

  /// Подпись для шапки: «Режим: Сотрудник».
  String get modeLabel => 'Режим: $label';

  /// Краткое описание возможностей роли для экрана входа.
  String get description => switch (this) {
        Role.employee => 'Остатки, история, отметки «взял / положил»',
        Role.purchaser => 'Остатки, закупка, история, минимальный запас',
        Role.admin => 'Всё, включая калибровку и коррекцию остатка',
      };
}
