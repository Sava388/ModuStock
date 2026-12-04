/// Перечисление, которое сериализуется в JSON строкой [json].
abstract interface class JsonEnum {
  String get json;
}

/// Ищет значение по строке из JSON. Если не найдено, возвращает [fallback].
T enumFromJson<T extends JsonEnum>(
  List<T> values,
  Object? raw, {
  required T fallback,
}) {
  for (final value in values) {
    if (value.json == raw) return value;
  }
  return fallback;
}
