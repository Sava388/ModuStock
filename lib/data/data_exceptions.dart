/// Ошибки слоя данных. Экран выбирает состояние по типу ошибки:
/// сеть означает «офлайн» или «Повторить», проверка означает сообщение под полем.
sealed class DataSourceException implements Exception {
  const DataSourceException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Нет сети, сервер недоступен или истёк таймаут.
final class NetworkException extends DataSourceException {
  const NetworkException([super.message = 'Нет связи с сервером']);
}

/// Сервер ответил ошибкой (код ответа, если известен).
final class ServerException extends DataSourceException {
  const ServerException(super.message, {this.statusCode});

  final int? statusCode;
}

/// Ячейка или другая сущность не найдена.
final class NotFoundException extends DataSourceException {
  const NotFoundException([super.message = 'Не найдено']);
}

/// Некорректные данные: пустой комментарий, неположительная масса и т. п.
final class ValidationException extends DataSourceException {
  const ValidationException(super.message);
}

/// У роли нет права на действие. Бросается обёрткой прав (этап 4).
final class PermissionDeniedException extends DataSourceException {
  const PermissionDeniedException([super.message = 'Недостаточно прав']);
}
