enum CategoryType {
  income('income'),
  expense('expense');

  const CategoryType(this.storageValue);

  final String storageValue;

  static CategoryType fromStorage(String value) => switch (value) {
    'income' => CategoryType.income,
    'expense' => CategoryType.expense,
    _ => throw ArgumentError.value(value, 'value', 'Unknown category type.'),
  };
}

class Category {
  const Category({
    required this.id,
    required this.nameFa,
    required this.nameEn,
    required this.type,
    required this.isSystem,
    required this.isArchived,
  });

  final String id;
  final String nameFa;
  final String nameEn;
  final CategoryType type;
  final bool isSystem;
  final bool isArchived;

  String nameFor(String languageCode) => languageCode == 'fa' ? nameFa : nameEn;
}
