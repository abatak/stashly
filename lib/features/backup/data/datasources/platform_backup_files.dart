import 'package:file_selector/file_selector.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the share sheet with the backup, so it can be saved to Files, a
/// cloud drive or sent to another device.
Future<void> shareBackupFile(String path) async {
  await SharePlus.instance.share(
    ShareParams(files: [XFile(path, mimeType: 'application/zip')]),
  );
}

/// Lets the user choose a backup ZIP. Null when cancelled.
Future<String?> pickBackupFile() async {
  const backups = XTypeGroup(
    label: 'Stashly backup',
    extensions: ['zip'],
    mimeTypes: ['application/zip'],
    uniformTypeIdentifiers: ['public.zip-archive'],
  );
  final file = await openFile(acceptedTypeGroups: [backups]);
  return file?.path;
}
