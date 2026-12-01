enum TransferFailure {
  sourceUnavailable,
  destinationUnavailable,
  currencyMismatch,
}

class TransferException implements Exception {
  const TransferException(this.failure);

  final TransferFailure failure;

  @override
  String toString() => 'TransferException(${failure.name})';
}
