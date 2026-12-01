import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

abstract interface class BackupFileService {
  Future<bool> saveBackup(Uint8List bytes);

  Future<Uint8List?> pickBackup();
}

class PlatformBackupFileService implements BackupFileService {
  @override
  Future<bool> saveBackup(Uint8List bytes) async {
    final result = await FilePicker.saveFile(
      fileName: 'personal-finance-backup.pfa',
      bytes: bytes,
      mimeType: 'application/octet-stream',
    );
    return result != null;
  }

  @override
  Future<Uint8List?> pickBackup() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pfa'],
    );
    if (files.isEmpty) return null;
    final file = files.first;
    final bytes = await file.readAsBytes();
    return Uint8List.fromList(bytes);
  }
}
