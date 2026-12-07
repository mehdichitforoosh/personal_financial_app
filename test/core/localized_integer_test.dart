import 'package:flutter_test/flutter_test.dart';
import 'package:personal_financial_app/core/money/money_formatter.dart';
import 'package:personal_financial_app/core/utils/localized_integer.dart';
import 'package:personal_financial_app/core/utils/localized_quantity.dart';

void main() {
  test('parses Latin, Persian, and Arabic digits exactly', () {
    expect(parseLocalizedInteger('1,234,567'), 1234567);
    expect(parseLocalizedInteger('۱٬۲۳۴٬۵۶۷'), 1234567);
    expect(parseLocalizedInteger('١٢٣٤٥٦٧'), 1234567);
  });

  test('rejects decimals and non-numeric input', () {
    expect(parseLocalizedInteger('12.50'), isNull);
    expect(parseLocalizedInteger('amount'), isNull);
    expect(parseLocalizedInteger(''), isNull);
    expect(parseLocalizedInteger('1,,234'), isNull);
    expect(parseLocalizedInteger('12,34'), isNull);
    expect(parseLocalizedInteger('1,234٬567'), isNull);
  });

  test('accepts correctly grouped integer digits and signed int64 bounds', () {
    expect(parseLocalizedInteger('1,234,567'), 1234567);
    expect(parseLocalizedInteger('۱٬۲۳۴٬۵۶۷'), 1234567);
    expect(
      parseLocalizedInteger('-9,223,372,036,854,775,808'),
      -9223372036854775808,
    );
    expect(parseLocalizedInteger('9,223,372,036,854,775,808'), isNull);
  });

  test(
    'parses decimal amounts into exact minor units without floating point',
    () {
      expect(parseLocalizedAmountMinor('12.3', scale: 2), 1230);
      expect(parseLocalizedAmountMinor('۱۲٫۳۴', scale: 2), 1234);
      expect(parseLocalizedAmountMinor('-0.05', scale: 2), -5);
      expect(parseLocalizedAmountMinor('1.234', scale: 2), isNull);
      expect(parseLocalizedAmountMinor('12.3', scale: 0), isNull);
      expect(parseLocalizedAmountMinor('1,234.50', scale: 2), 123450);
      expect(parseLocalizedAmountMinor('12,,3.50', scale: 2), isNull);
      expect(parseLocalizedAmountMinor('12.345', scale: 2), isNull);
      expect(parseLocalizedAmountMinor('0.000001', scale: 6), 1);
      expect(
        parseLocalizedAmountMinor('92233720368547758.08', scale: 2),
        isNull,
      );
    },
  );

  test('formats minor units using the currency precision', () {
    expect(
      MoneyFormatter.format(
        amountMinor: 123450,
        currencyCode: 'USD',
        languageCode: 'en',
      ),
      '1,234.50 USD',
    );
    expect(
      MoneyFormatter.format(
        amountMinor: 1234,
        currencyCode: 'IRR',
        languageCode: 'en',
      ),
      '1,234 IRR',
    );
    expect(
      MoneyFormatter.format(
        amountMinor: -1,
        currencyCode: 'USD',
        languageCode: 'en',
      ),
      '-0.01 USD',
    );
    expect(
      MoneyFormatter.format(
        amountMinor: 9223372036854775807,
        currencyCode: 'USD',
        languageCode: 'en',
      ),
      '92,233,720,368,547,758.07 USD',
    );
    expect(
      MoneyFormatter.format(
        amountMinor: -9223372036854775808,
        currencyCode: 'USD',
        languageCode: 'en',
      ),
      '-92,233,720,368,547,758.08 USD',
    );
    expect(
      MoneyFormatter.format(
        amountMinor: -20000000,
        currencyCode: 'IRR',
        languageCode: 'fa',
      ),
      '\u200E-۲۰٬۰۰۰٬۰۰۰ ریال',
    );
  });

  test(
    'parses exact localized scaled quantities and enforces int64 bounds',
    () {
      final persian = parseLocalizedQuantity('۱٬۲۳۴٫۵۶', scale: 2);
      expect(persian?.value, 123456);
      expect(persian?.scale, 2);
      final arabic = parseLocalizedQuantity('١٢٫٣', scale: 1);
      expect(arabic?.value, 123);
      expect(arabic?.scale, 1);
      expect(
        parseLocalizedQuantity('9,223,372,036,854,775,807', scale: 0)?.value,
        9223372036854775807,
      );
      for (final malformed in [
        '',
        '0',
        '-1',
        '+1',
        '1.234',
        '1..2',
        '1,23',
        'abc',
        '9223372036854775808',
      ]) {
        expect(
          parseLocalizedQuantity(malformed, scale: 2),
          isNull,
          reason: malformed,
        );
      }
      expect(parseLocalizedQuantity('1.0', scale: 7), isNull);
      expect(parseLocalizedQuantity('1.0', scale: 0), isNull);
      expect(parseLocalizedQuantity('1.0000001', scale: 6), isNull);
      expect(parseLocalizedQuantity('92233720368547758.08', scale: 2), isNull);
    },
  );
}
