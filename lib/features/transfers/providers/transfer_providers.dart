import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/database/database_helper.dart';
import '../data/sqlite_transfer_repository.dart';
import '../domain/create_transfer.dart';
import '../domain/transfer_repository.dart';

final transferRepositoryProvider = Provider<TransferRepository>((ref) {
  return SqliteTransferRepository(DatabaseHelper.instance);
});

final createTransferProvider = Provider<CreateTransfer>((ref) {
  return CreateTransfer(ref.watch(transferRepositoryProvider));
});
