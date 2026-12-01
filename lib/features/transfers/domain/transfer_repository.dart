import 'transfer.dart';

abstract interface class TransferRepository {
  Future<void> create(Transfer transfer);
}
