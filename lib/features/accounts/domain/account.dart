enum AccountType {
  bank,
  cash,
  savings,
  wallet,
  other;

  String get storageValue => name;

  static AccountType fromStorage(String value) {
    return AccountType.values.firstWhere(
      (type) => type.storageValue == value,
      orElse: () => AccountType.other,
    );
  }
}

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.currencyCode,
    required this.openingBalanceMinor,
    required this.currentBalanceMinor,
    required this.openingBalanceDate,
    this.accountNumber,
    this.isArchived = false,
  });

  final String id;
  final String name;
  final AccountType type;
  final String currencyCode;
  final int openingBalanceMinor;
  final int currentBalanceMinor;
  final DateTime openingBalanceDate;
  final String? accountNumber;
  final bool isArchived;
}
