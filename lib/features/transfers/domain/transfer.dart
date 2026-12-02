class Transfer {
  const Transfer({
    required this.id,
    required this.sourceAccountId,
    required this.destinationAccountId,
    required this.amountMinor,
    required this.currencyCode,
    required this.occurredAt,
    this.destinationAmountMinor,
    this.destinationCurrencyCode,
    this.note,
  });

  final String id;
  final String sourceAccountId;
  final String destinationAccountId;
  final int amountMinor;
  final String currencyCode;
  final int? destinationAmountMinor;
  final String? destinationCurrencyCode;
  final DateTime occurredAt;
  final String? note;
}
