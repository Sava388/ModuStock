/// Результат проверки адреса сервера.
class ServerUrlCheck {
  const ServerUrlCheck.valid(Uri this.uri) : error = null;

  const ServerUrlCheck.invalid(String this.error) : uri = null;

  final Uri? uri;
  final String? error;

  bool get isValid => uri != null;
}

/// Проверяет адрес сервера из настроек.
///
/// Это дополнительная мера: окончательное решение о разрешении открытого
/// HTTP принимает Android через network_security_config. Адрес с http://
/// допускается только для локальной сети, для остальных нужен https://.
ServerUrlCheck validateServerUrl(String input) {
  final text = input.trim();
  if (text.isEmpty) {
    return const ServerUrlCheck.invalid('Укажите адрес сервера');
  }
  final parsed = Uri.tryParse(text);
  if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) {
    return const ServerUrlCheck.invalid(
      'Адрес должен выглядеть так: http://192.168.0.100:8000 или https://example.com',
    );
  }
  final scheme = parsed.scheme.toLowerCase();
  if (scheme != 'http' && scheme != 'https') {
    return const ServerUrlCheck.invalid('Допустимы только http:// и https://');
  }
  if (parsed.hasQuery || parsed.hasFragment) {
    return const ServerUrlCheck.invalid(
      'Уберите из адреса часть после знаков ? и #',
    );
  }
  if (scheme == 'http' && !isLocalHost(parsed.host)) {
    return const ServerUrlCheck.invalid(
      'Адрес без шифрования (http://) допустим только в локальной сети. '
      'Для внешнего сервера используйте https://',
    );
  }
  final path = parsed.path.endsWith('/')
      ? parsed.path.substring(0, parsed.path.length - 1)
      : parsed.path;
  return ServerUrlCheck.valid(parsed.replace(path: path));
}

/// Локальный ли хост: localhost, *.local, loopback и частные диапазоны IPv4
/// (10/8, 127/8, 172.16/12, 192.168/16).
bool isLocalHost(String host) {
  final value = host.toLowerCase();
  if (value == 'localhost' || value == '::1' || value.endsWith('.local')) {
    return true;
  }
  final parts = value.split('.');
  if (parts.length != 4) return false;
  final numbers = <int>[];
  for (final part in parts) {
    final number = int.tryParse(part);
    if (number == null || number < 0 || number > 255) return false;
    numbers.add(number);
  }
  final a = numbers[0];
  final b = numbers[1];
  return a == 10 ||
      a == 127 ||
      (a == 192 && b == 168) ||
      (a == 172 && b >= 16 && b <= 31);
}
