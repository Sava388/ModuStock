import '../utils/json_enum.dart';

/// Роль пользователя. Права для ролей описываются отдельно (этап 4).
enum Role implements JsonEnum {
  employee('employee'),
  purchaser('purchaser'),
  admin('admin');

  const Role(this.json);

  @override
  final String json;
}
