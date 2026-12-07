import 'package:intl/intl.dart';

import 'currency_precision.dart';

class MoneyFormatter {
  const MoneyFormatter._();

  static String format({
    required int amountMinor,
    required String currencyCode,
    required String languageCode,
  }) => formatBigInt(
    amountMinor: BigInt.from(amountMinor),
    currencyCode: currencyCode,
    languageCode: languageCode,
  );

  static String formatBigInt({
    required BigInt amountMinor,
    required String currencyCode,
    required String languageCode,
  }) {
    final locale = languageCode == 'fa' ? 'fa_IR' : 'en_US';
    final scale = minorUnitScaleFor(currencyCode);
    final formatter = NumberFormat.decimalPattern(locale);
    final divisor = BigInt.from(_powerOfTen(scale));
    final absoluteAmount = amountMinor.abs();
    final whole = absoluteAmount ~/ divisor;
    final remainder = (absoluteAmount % divisor).toInt();
    final formattedWhole = whole <= BigInt.from(9223372036854775807)
        ? formatter.format(whole.toInt())
        : _formatBigInteger(whole, formatter, languageCode);
    final isNegative = amountMinor < BigInt.zero;
    final sign = isNegative ? (languageCode == 'fa' ? '\u200E-' : '-') : '';
    final fraction = scale == 0
        ? ''
        : '.${_localizeDigits(remainder.toString().padLeft(scale, '0'), languageCode)}';
    final amount = '$sign$formattedWhole$fraction';
    final currencyName = switch ((languageCode, currencyCode)) {
      ('fa', 'IRR') => 'ریال',
      (_, 'IRR') => 'IRR',
      (_, final code) => code,
    };
    return '$amount $currencyName';
  }

  static int _powerOfTen(int scale) {
    var value = 1;
    for (var index = 0; index < scale; index++) {
      value *= 10;
    }
    return value;
  }

  static String _localizeDigits(String value, String languageCode) {
    if (languageCode != 'fa') {
      return value;
    }
    const englishDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    var result = value;
    for (var i = 0; i < 10; i++) {
      result = result.replaceAll(englishDigits[i], persianDigits[i]);
    }
    return result;
  }

  static String _formatBigInteger(
    BigInt value,
    NumberFormat formatter,
    String languageCode,
  ) {
    final digits = value.toString();
    final groups = <String>[];
    var end = digits.length;
    while (end > 0) {
      final start = end > 3 ? end - 3 : 0;
      groups.insert(
        0,
        _localizeDigits(digits.substring(start, end), languageCode),
      );
      end = start;
    }
    return groups.join(formatter.symbols.GROUP_SEP);
  }
}
