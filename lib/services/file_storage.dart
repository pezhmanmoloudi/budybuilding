import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/models.dart';

class FileStorage {
  FileStorage(this.rootDirectory);

  static const _folder = 'attachments';
  static const _videoExtensions = {'mp4', 'mov', 'm4v', '3gp', 'webm', 'mkv', 'avi'};
  static const _mimeTypes = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'gif': 'image/gif',
    'webp': 'image/webp',
    'heic': 'image/heic',
    'heif': 'image/heif',
    'mp4': 'video/mp4',
    'm4v': 'video/mp4',
    'mov': 'video/quicktime',
    '3gp': 'video/3gpp',
    'webm': 'video/webm',
    'mkv': 'video/x-matroska',
    'pdf': 'application/pdf',
    'doc': 'application/msword',
    'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'xls': 'application/vnd.ms-excel',
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'ppt': 'application/vnd.ms-powerpoint',
    'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'txt': 'text/plain',
    'csv': 'text/csv',
    'rtf': 'application/rtf',
    'zip': 'application/zip',
  };

  final Directory rootDirectory;
  final _random = Random();

  static Future<FileStorage> create() async => FileStorage(await getApplicationDocumentsDirectory());

  File resolve(String relPath) => File(p.join(rootDirectory.path, relPath));

  Future<Attachment> importFile(
    String sourcePath, {
    required AttachmentCategory category,
    String? originalName,
  }) async {
    final name = (originalName == null || originalName.isEmpty) ? p.basename(sourcePath) : originalName;
    final dotExtension = p.extension(name).toLowerCase();
    final extension = dotExtension.isEmpty ? '' : dotExtension.substring(1);

    await Directory(p.join(rootDirectory.path, _folder)).create(recursive: true);
    final uniqueName = '${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 30)}$dotExtension';
    final relPath = p.join(_folder, uniqueName);
    final copy = await File(sourcePath).copy(resolve(relPath).path);

    return Attachment(
      category: category,
      isVideo: category == AttachmentCategory.media && _videoExtensions.contains(extension),
      relPath: relPath,
      originalName: name,
      sizeBytes: await copy.length(),
      mime: _mimeTypes[extension],
      createdAt: DateTime.now(),
    );
  }

  Future<void> delete(String relPath) async {
    final file = resolve(relPath);
    if (await file.exists()) {
      await file.delete();
    }
  }
}
