enum AccountHistoryKind { income, expense, transferSent, transferReceived }

class AccountHistoryEntry {
  const AccountHistoryEntry({
    required this.id,
    required this.kind,
    required this.amountMinor,
    required this.currencyCode,
    required this.occurredAt,
    this.note,
    this.categoryNameFa,
    this.categoryNameEn,
    this.otherAccountName,
  });

  final String id;
  final AccountHistoryKind kind;

  /// Always a positive magnitude; [kind] describes its account-balance effect.
  final int amountMinor;
  final String currencyCode;
  final DateTime occurredAt;
  final String? note;
  final String? categoryNameFa;
  final String? categoryNameEn;
  final String? otherAccountName;

  String categoryNameFor(String languageCode) =>
      languageCode == 'fa' ? categoryNameFa ?? '' : categoryNameEn ?? '';
}
