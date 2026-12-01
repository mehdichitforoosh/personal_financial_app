import 'localized_integer.dart';

class ScaledQuantity {
  const ScaledQuantity({required this.value, required this.scale});

  final int value;
  final int scale;
}

ScaledQuantity? parseLocalizedQuantity(String value, {required int scale}) {
  if (scale < 0 || scale > 6) return null;
  final normalized = normalizeLocalizedDigits(
    value.trim(),
  ).replaceAll('\u066B', '.');
  if (normalized.isEmpty ||
      normalized.startsWith('-') ||
      normalized.startsWith('+') ||
      normalized.split('.').length > 2) {
    return null;
  }
  final parts = normalized.split('.');
  final whole = _parseQuantityInteger(parts.first);
  if (whole == null) return null;
  final fraction = parts.length == 1 ? '' : parts[1];
  if (parts.length == 2 &&
      (scale == 0 ||
          fraction.isEmpty ||
          !RegExp(r'^\d+$').hasMatch(fraction) ||
          fraction.length > scale)) {
    return null;
  }
  final multiplier = BigInt.from(10).pow(scale);
  final minor =
      whole * multiplier +
      (fraction.isEmpty
          ? BigInt.zero
          : BigInt.parse(fraction.padRight(scale, '0')));
  if (minor <= BigInt.zero || minor > _maxInt64) return null;
  return ScaledQuantity(value: minor.toInt(), scale: scale);
}

BigInt? _parseQuantityInteger(String value) {
  if (RegExp(r'^\d+$').hasMatch(value)) return BigInt.parse(value);
  final grouped = RegExp(r'^(\d{1,3})([,،٬\s])(\d{3}(?:\2\d{3})*)$');
  if (!grouped.hasMatch(value)) return null;
  return BigInt.parse(value.replaceAll(RegExp(r'[,،٬\s]'), ''));
}

final BigInt _maxInt64 = BigInt.parse('9223372036854775807');
