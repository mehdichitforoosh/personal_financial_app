class TransactionCategory {
  const TransactionCategory({
    required this.id,
    required this.nameFa,
    required this.nameEn,
    required this.kind,
  });

  final String id;
  final String nameFa;
  final String nameEn;
  final String kind;

  String nameFor(String languageCode) => languageCode == 'fa' ? nameFa : nameEn;
}
