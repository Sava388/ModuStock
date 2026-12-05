/// Версия приложения. Совпадает с version в pubspec.yaml; при смене версии
/// обновить вручную.
const String appVersion = '0.1.0+1';

/// «только что», «25 с назад», «5 мин назад», «3 ч назад», «2 дн. назад».
String formatAgo(DateTime timestamp, DateTime now) {
  final diff = now.difference(timestamp);
  if (diff.inSeconds < 10) return 'только что';
  if (diff.inSeconds < 60) return '${diff.inSeconds} с назад';
  if (diff.inMinutes < 60) return '${diff.inMinutes} мин назад';
  if (diff.inHours < 24) return '${diff.inHours} ч назад';
  return '${diff.inDays} дн. назад';
}

/// Дата и время по местному часовому поясу: 04.12 09:05.
String formatDateTime(DateTime time) {
  final t = time.toLocal();
  return '${_two(t.day)}.${_two(t.month)} ${_two(t.hour)}:${_two(t.minute)}';
}

/// Число с десятичной запятой без лишних нулей: 206,8 или 30.
String formatNumber(double value, {int digits = 1}) {
  var text = value.toStringAsFixed(digits);
  if (text.contains('.')) {
    while (text.endsWith('0')) {
      text = text.substring(0, text.length - 1);
    }
    if (text.endsWith('.')) {
      text = text.substring(0, text.length - 1);
    }
  }
  return text.replaceAll('.', ',');
}

String formatMass(double grams) => '${formatNumber(grams)} г';

/// Разбирает число, принимая и запятую, и точку. Для ошибки возвращает null.
double? parseDecimal(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

String _two(int value) => value.toString().padLeft(2, '0');
