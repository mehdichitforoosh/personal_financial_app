enum TransactionKind {
  income,
  expense;

  String get storageValue => name;

  int get ledgerSign => this == income ? 1 : -1;
}
