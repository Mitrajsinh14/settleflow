import 'dart:math';

abstract final class IdGenerator {
  static final Random _random = Random();
  static int _counter = 0;

  static String next(String prefix) {
    _counter += 1;
    final micros = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final rand = _random.nextInt(1 << 20).toRadixString(36);
    return '${prefix}_${micros}_${_counter}_$rand';
  }
}
