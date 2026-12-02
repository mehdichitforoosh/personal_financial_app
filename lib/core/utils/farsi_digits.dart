String localizeNumber(Object? value, String languageCode) {
  if (value == null) return '';
  final str = value.toString();
  if (languageCode != 'fa') return str;
  const englishDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  const persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  var result = str;
  for (var i = 0; i < 10; i++) {
    result = result.replaceAll(englishDigits[i], persianDigits[i]);
  }
  return result;
}
