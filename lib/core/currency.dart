import 'dart:math' as math;

/// Immutable currency metadata with exact minor-unit scale.
class CurrencyConfig {
  const CurrencyConfig({
    required this.code,
    required this.symbol,
    required this.name,
    required this.decimalDigits,
    this.useIndianGrouping = false,
  });

  final String code;
  final String symbol;
  final String name;
  final int decimalDigits;
  final bool useIndianGrouping;

  int get minorFactor => math.pow(10, decimalDigits).toInt();

  /// Formats an integer minor-unit amount (e.g. paise/cents) accurately
  /// with zero floating-point rounding.
  String formatMinor(
    int amountMinor, {
    bool showSign = false,
    bool trimZeroDecimals = false,
  }) {
    final isNegative = amountMinor < 0;
    final absMinor = amountMinor.abs();
    final factor = minorFactor;
    final whole = absMinor ~/ factor;
    final fraction = absMinor % factor;

    final wholeText = useIndianGrouping
        ? _groupIndian(whole.toString())
        : _groupWestern(whole.toString());

    String fractionText = '';
    if (decimalDigits > 0 && !(trimZeroDecimals && fraction == 0)) {
      fractionText = '.${fraction.toString().padLeft(decimalDigits, '0')}';
    }

    final signPrefix = isNegative
        ? '-'
        : (showSign && amountMinor > 0 ? '+' : '');

    return '$signPrefix$symbol$wholeText$fractionText';
  }

  /// Safely parses a decimal user input string into integer minor units.
  /// Returns null if invalid or negative.
  int? parseToMinor(String rawInput) {
    final cleaned = rawInput.replaceAll(',', '').replaceAll(' ', '').trim();
    if (cleaned.isEmpty) return null;

    final regex = RegExp(r'^\d+(?:\.\d+)?$');
    if (!regex.hasMatch(cleaned)) return null;

    final parts = cleaned.split('.');
    final wholePart = int.tryParse(parts[0]);
    if (wholePart == null) return null;

    if (decimalDigits == 0) {
      if (parts.length > 1 && int.tryParse(parts[1]) != 0) {
        return null;
      }
      return wholePart;
    }

    String fracStr = parts.length > 1 ? parts[1] : '';
    if (fracStr.length > decimalDigits) {
      return null;
    }
    fracStr = fracStr.padRight(decimalDigits, '0');
    final fracPart = int.tryParse(fracStr) ?? 0;

    return (wholePart * minorFactor) + fracPart;
  }

  /// Formats minor units as an editable plain decimal string (no currency symbol).
  String formatPlain(int amountMinor) {
    final absMinor = amountMinor.abs();
    if (decimalDigits == 0) return absMinor.toString();
    final whole = absMinor ~/ minorFactor;
    final fraction = (absMinor % minorFactor).toString().padLeft(decimalDigits, '0');
    return '$whole.$fraction';
  }

  static String _groupWestern(String digits) {
    if (digits.length <= 3) return digits;
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write(',');
      }
    }
    return buffer.toString();
  }

  static String _groupIndian(String digits) {
    if (digits.length <= 3) return digits;
    final lastThree = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    final buffer = StringBuffer();
    for (var i = 0; i < rest.length; i++) {
      final remaining = rest.length - i;
      buffer.write(rest[i]);
      if (remaining > 1 && remaining % 2 == 1) {
        buffer.write(',');
      }
    }
    return '${buffer.toString()},$lastThree';
  }
}

abstract final class Currencies {
  static const inr = CurrencyConfig(
    code: 'INR',
    symbol: '₹',
    name: 'Indian Rupee',
    decimalDigits: 2,
    useIndianGrouping: true,
  );
  static const usd = CurrencyConfig(
    code: 'USD',
    symbol: r'$',
    name: 'US Dollar',
    decimalDigits: 2,
  );
  static const eur = CurrencyConfig(
    code: 'EUR',
    symbol: '€',
    name: 'Euro',
    decimalDigits: 2,
  );
  static const gbp = CurrencyConfig(
    code: 'GBP',
    symbol: '£',
    name: 'British Pound',
    decimalDigits: 2,
  );
  static const jpy = CurrencyConfig(
    code: 'JPY',
    symbol: '¥',
    name: 'Japanese Yen',
    decimalDigits: 0,
  );

  static const List<CurrencyConfig> all = [inr, usd, eur, gbp, jpy];

  static CurrencyConfig byCode(String code) {
    return all.firstWhere(
      (c) => c.code.toUpperCase() == code.toUpperCase(),
      orElse: () => inr,
    );
  }
}
