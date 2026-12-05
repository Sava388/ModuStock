import '../data/data_exceptions.dart';

/// Понятный пользователю текст ошибки.
String userMessage(Object error) => error is DataSourceException
    ? error.message
    : 'Что-то пошло не так. Попробуйте ещё раз';
