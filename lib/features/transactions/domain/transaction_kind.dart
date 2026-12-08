enum TransactionKind {
  income,
  expense,
  transfer;

  String get storageValue => name;

  int get ledgerSign => this == income ? 1 : (this == expense ? -1 : 0);
}
