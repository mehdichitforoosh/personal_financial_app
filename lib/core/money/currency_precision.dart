const supportedCurrencyCodes = ['IRR', 'TOMAN', 'USD', 'EUR'];

bool isSupportedCurrencyCode(String currencyCode) =>
    supportedCurrencyCodes.contains(currencyCode);

int minorUnitScaleFor(String currencyCode) {
  return switch (currencyCode) {
    'USD' || 'EUR' => 2,
    _ => 0,
  };
}
