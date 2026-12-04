/// Генератор идентификаторов со счётчиком (например, EV-000001).
///
/// Счётчик сбрасывается при перезапуске приложения, этого достаточно для
/// демо-режима. В режиме сервера идентификаторы назначает сервер.
class IdGenerator {
  IdGenerator({this.prefix = 'EV'});

  final String prefix;
  int _counter = 0;

  String next() {
    _counter += 1;
    return '$prefix-${_counter.toString().padLeft(6, '0')}';
  }
}
