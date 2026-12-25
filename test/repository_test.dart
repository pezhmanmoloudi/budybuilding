import 'dart:io';

import 'package:budybuling/data/athlete_repository.dart';
import 'package:budybuling/data/database.dart';
import 'package:budybuling/data/models.dart';
import 'package:budybuling/services/file_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory tempDir;
  late String dbPath;
  late Database db;
  late FileStorage storage;
  late AthleteRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('budybuling_test_');
    dbPath = p.join(tempDir.path, 'test.db');
    storage = FileStorage(tempDir);
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: dbPath);
    repository = AthleteRepository(db, storage);
  });

  tearDown(() async {
    await db.close();
    await tempDir.delete(recursive: true);
  });

  Athlete newAthlete(String name) => Athlete(
        fullName: name,
        heightCm: 180,
        weightKg: 80,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

  Future<Attachment> importSample(String name, AttachmentCategory category) async {
    final source = File(p.join(tempDir.path, 'source_$name'))..writeAsStringSync('sample $name');
    return storage.importFile(source.path, category: category, originalName: name);
  }

  test('saves an athlete with copied attachments and reads them back', () async {
    final photo = await importSample('photo.jpg', AttachmentCategory.media);
    final video = await importSample('clip.mp4', AttachmentCategory.media);
    final pdf = await importSample('plan.pdf', AttachmentCategory.document);

    final id = await repository.saveAthlete(newAthlete('Ali'), added: [photo, video, pdf]);

    final saved = await repository.getAthlete(id);
    expect(saved!.fullName, 'Ali');
    expect(saved.bmi!.toStringAsFixed(1), '24.7');

    final attachments = await repository.attachmentsOf(id);
    expect(attachments.map((a) => a.originalName), ['photo.jpg', 'clip.mp4', 'plan.pdf']);
    expect(attachments[0].isVideo, isFalse);
    expect(attachments[1].isVideo, isTrue);
    expect(attachments[2].category, AttachmentCategory.document);
    expect(attachments[2].mime, 'application/pdf');
    for (final attachment in attachments) {
      expect(p.isRelative(attachment.relPath), isTrue);
      expect(storage.resolve(attachment.relPath).existsSync(), isTrue);
    }
  });

  test('updating removes dropped attachments and their files', () async {
    final photo = await importSample('photo.jpg', AttachmentCategory.media);
    final id = await repository.saveAthlete(newAthlete('Ali'), added: [photo]);
    final stored = (await repository.attachmentsOf(id)).single;

    final current = (await repository.getAthlete(id))!;
    final edited = Athlete(
      id: current.id,
      fullName: 'Ali Reza',
      createdAt: current.createdAt,
      updatedAt: DateTime.now(),
    );
    await repository.saveAthlete(edited, removed: [stored]);

    expect((await repository.getAthlete(id))!.fullName, 'Ali Reza');
    expect(await repository.attachmentsOf(id), isEmpty);
    expect(storage.resolve(stored.relPath).existsSync(), isFalse);
  });

  test('deleting athletes removes their rows, attachments and files', () async {
    final photo = await importSample('photo.jpg', AttachmentCategory.media);
    final pdf = await importSample('plan.pdf', AttachmentCategory.document);
    final keep = await repository.saveAthlete(newAthlete('Keep'));
    final first = await repository.saveAthlete(newAthlete('First'), added: [photo]);
    final second = await repository.saveAthlete(newAthlete('Second'), added: [pdf]);

    await repository.deleteAthletes([first, second]);

    final remaining = await repository.listAthletes();
    expect(remaining.map((a) => a.id), [keep]);
    expect(await db.query('attachments'), isEmpty);
    expect(storage.resolve(photo.relPath).existsSync(), isFalse);
    expect(storage.resolve(pdf.relPath).existsSync(), isFalse);
  });

  test('data persists after the database is closed and reopened', () async {
    final photo = await importSample('photo.jpg', AttachmentCategory.media);
    final id = await repository.saveAthlete(newAthlete('Ali'), added: [photo]);
    await db.close();

    db = await AppDatabase.open(factory: databaseFactoryFfi, path: dbPath);
    final reopened = AthleteRepository(db, FileStorage(tempDir));

    expect((await reopened.getAthlete(id))!.fullName, 'Ali');
    final attachment = (await reopened.attachmentsOf(id)).single;
    expect(FileStorage(tempDir).resolve(attachment.relPath).existsSync(), isTrue);
  });
}
