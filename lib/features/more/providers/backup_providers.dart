import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/database/database_helper.dart';
import '../data/backup_file_service.dart';
import '../data/backup_repository.dart';

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => SqliteBackupRepository(DatabaseHelper.instance),
);

final backupFileServiceProvider = Provider<BackupFileService>(
  (ref) => PlatformBackupFileService(),
);
