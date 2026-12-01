class CurrencyTable {
  static const tableName = 'currencies';
  static const code = 'code';
  static const nameFa = 'name_fa';
  static const nameEn = 'name_en';
  static const minorUnitScale = 'minor_unit_scale';
  static const irrEquivalentNumerator = 'irr_equivalent_numerator';
  static const irrEquivalentDenominator = 'irr_equivalent_denominator';
  static const isActive = 'is_active';
  static const createdAt = 'created_at';

  static const createTable =
      '''
    CREATE TABLE $tableName (
      $code TEXT PRIMARY KEY,
      $nameFa TEXT NOT NULL,
      $nameEn TEXT NOT NULL,
      $minorUnitScale INTEGER NOT NULL CHECK ($minorUnitScale BETWEEN 0 AND 6),
      $irrEquivalentNumerator INTEGER,
      $irrEquivalentDenominator INTEGER,
      $isActive INTEGER NOT NULL DEFAULT 1 CHECK ($isActive IN (0, 1)),
      $createdAt TEXT NOT NULL,
      CHECK (
        ($irrEquivalentNumerator IS NULL AND $irrEquivalentDenominator IS NULL)
        OR ($irrEquivalentNumerator > 0 AND $irrEquivalentDenominator > 0)
      )
    )
  ''';

  static const seedCurrencies = [
    {
      code: 'IRR',
      nameFa: 'ریال',
      nameEn: 'Iranian rial',
      minorUnitScale: 0,
      irrEquivalentNumerator: 1,
      irrEquivalentDenominator: 1,
      isActive: 1,
    },
    {
      code: 'TOMAN',
      nameFa: 'تومان',
      nameEn: 'Toman',
      minorUnitScale: 0,
      irrEquivalentNumerator: 10,
      irrEquivalentDenominator: 1,
      isActive: 1,
    },
    {
      code: 'USD',
      nameFa: 'دلار آمریکا',
      nameEn: 'US dollar',
      minorUnitScale: 2,
      irrEquivalentNumerator: null,
      irrEquivalentDenominator: null,
      isActive: 1,
    },
    {
      code: 'EUR',
      nameFa: 'یورو',
      nameEn: 'Euro',
      minorUnitScale: 2,
      irrEquivalentNumerator: null,
      irrEquivalentDenominator: null,
      isActive: 1,
    },
  ];
}
