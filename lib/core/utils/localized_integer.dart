int? parseLocalizedInteger(String value) {
  final normalized = normalizeLocalizedDigits(value.trim());
  final isNegative = normalized.startsWith('-');
  final unsigned = isNegative ? normalized.substring(1) : normalized;
  final integer = _parseGroupedInteger(unsigned);
  return integer == null ? null : _toSqliteInt(isNegative ? -integer : integer);
}

int? parseLocalizedAmountMinor(String value, {required int scale}) {
  if (scale < 0 || scale > 6) {
    return null;
  }

  final normalized = normalizeLocalizedDigits(
    value.trim(),
  ).replaceAll('\u066B', '.');
  if (normalized.isEmpty || '.'.allMatches(normalized).length > 1) {
    return null;
  }

  final isNegative = normalized.startsWith('-');
  final unsigned = isNegative ? normalized.substring(1) : normalized;
  final pieces = unsigned.split('.');
  if (pieces.length > 2 || (scale == 0 && pieces.length == 2)) {
    return null;
  }

  final whole = _parseGroupedInteger(pieces.first);
  final fractionText = pieces.length == 1 ? '' : pieces.last;
  if (whole == null ||
      (pieces.length == 2 &&
          !RegExp('^\\d{1,$scale}\$').hasMatch(fractionText))) {
    return null;
  }

  final multiplier = BigInt.from(_powerOfTen(scale));
  final fraction = fractionText.isEmpty
      ? BigInt.zero
      : BigInt.parse(fractionText.padRight(scale, '0'));
  final amount = whole * multiplier + fraction;
  return _toSqliteInt(isNegative ? -amount : amount);
}

String normalizeLocalizedDigits(String value) {
  return value
      .replaceAllMapped(
        RegExp(r'[۰-۹]'),
        (match) =>
            String.fromCharCode(match.group(0)!.codeUnitAt(0) - 0x06F0 + 0x30),
      )
      .replaceAllMapped(
        RegExp(r'[٠-٩]'),
        (match) =>
            String.fromCharCode(match.group(0)!.codeUnitAt(0) - 0x0660 + 0x30),
      );
}

int _powerOfTen(int scale) {
  var value = 1;
  for (var index = 0; index < scale; index++) {
    value *= 10;
  }
  return value;
}

BigInt? _parseGroupedInteger(String value) {
  if (RegExp(r'^\d+$').hasMatch(value)) {
    return BigInt.parse(value);
  }

  final grouped = RegExp(
    r'^(\d{1,3})([,،٬\s])(\d{3}(?:\2\d{3})*)$',
  ).firstMatch(value);
  if (grouped == null) {
    return null;
  }
  return BigInt.parse(value.replaceAll(RegExp(r'[,،٬\s]'), ''));
}

int? _toSqliteInt(BigInt value) {
  final minimum = BigInt.parse('-9223372036854775808');
  final maximum = BigInt.parse('9223372036854775807');
  if (value < minimum || value > maximum) {
    return null;
  }
  return int.tryParse(value.toString());
}
