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
        firstName: name,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

  Measurement newMeasurement(int athleteId, DateTime recordedAt, {double? weight, double? height}) => Measurement(
        athleteId: athleteId,
        recordedAt: recordedAt,
        values: {
          if (weight != null) MeasureField.weight: weight,
          if (height != null) MeasureField.height: height,
        },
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
      firstName: 'Ali',
      lastName: 'Reza',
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

  test('check-ins are created, listed newest first, edited and deleted', () async {
    final id = await repository.saveAthlete(newAthlete('Ali'));
    final sameDay = DateTime(2026, 12, 1);
    final older = await repository.saveMeasurement(newMeasurement(id, DateTime(2026, 11, 1), weight: 82));
    final first = await repository.saveMeasurement(newMeasurement(id, sameDay, weight: 80, height: 180));
    final second = await repository.saveMeasurement(newMeasurement(id, sameDay, weight: 79.5));

    var records = await repository.measurementsOf(id);
    expect(records.map((m) => m.id), [second, first, older]);
    expect(records[1].bmi!.toStringAsFixed(1), '24.7');
    expect((await repository.getAthlete(id))!.latestWeightKg, 79.5);

    final edited = records.first;
    await repository.saveMeasurement(Measurement(
      id: edited.id,
      athleteId: id,
      recordedAt: edited.recordedAt,
      values: const {MeasureField.weight: 79, MeasureField.chest: 105},
      notes: 'New cycle',
      createdAt: edited.createdAt,
      updatedAt: DateTime.now(),
    ));
    records = await repository.measurementsOf(id);
    expect(records.first[MeasureField.chest], 105);
    expect(records.first.notes, 'New cycle');
    expect((await repository.listAthletes()).single.latestWeightKg, 79);

    await repository.deleteMeasurement(second);
    expect((await repository.measurementsOf(id)).map((m) => m.id), [first, older]);
    expect((await repository.getAthlete(id))!.latestWeightKg, 80);
  });

  test('deleting an athlete removes their check-ins', () async {
    final keep = await repository.saveAthlete(newAthlete('Keep'));
    final gone = await repository.saveAthlete(newAthlete('Gone'));
    await repository.saveMeasurement(newMeasurement(keep, DateTime(2026, 12, 1), weight: 70));
    await repository.saveMeasurement(newMeasurement(gone, DateTime(2026, 12, 1), weight: 90));

    await repository.deleteAthletes([gone]);

    final rows = await db.query('measurements');
    expect(rows.map((row) => row['athlete_id']), [keep]);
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

  group('v1 to v2 migration', () {
    late String legacyPath;

    setUp(() async {
      legacyPath = p.join(tempDir.path, 'legacy.db');
      final legacy = await databaseFactoryFfi.openDatabase(
        legacyPath,
        options: OpenDatabaseOptions(
          version: 1,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE athletes (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                full_name TEXT NOT NULL,
                phone TEXT,
                age INTEGER,
                height_cm REAL,
                weight_kg REAL,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE attachments (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                athlete_id INTEGER NOT NULL,
                category TEXT NOT NULL,
                media_type TEXT,
                rel_path TEXT NOT NULL,
                original_name TEXT NOT NULL,
                size_bytes INTEGER NOT NULL DEFAULT 0,
                mime TEXT,
                created_at INTEGER NOT NULL,
                FOREIGN KEY (athlete_id) REFERENCES athletes (id) ON DELETE CASCADE
              )
            ''');
            await db.execute('CREATE INDEX idx_attachments_athlete ON attachments (athlete_id)');
          },
        ),
      );
      await legacy.insert('athletes', {
        'id': 1,
        'full_name': '  Ali Reza   Ahmadi ',
        'phone': '0912',
        'age': 25,
        'height_cm': 180,
        'weight_kg': 80,
        'created_at': 1000,
        'updated_at': 2000,
      });
      await legacy.insert('athletes', {'id': 2, 'full_name': 'Sara', 'created_at': 3000, 'updated_at': 3000});
      await legacy.insert('attachments', {
        'athlete_id': 1,
        'category': 'document',
        'rel_path': 'attachments/plan.pdf',
        'original_name': 'plan.pdf',
        'created_at': 1000,
      });
      await legacy.close();
    });

    test('splits names, moves height and weight into a first check-in and keeps attachments', () async {
      final upgraded = await AppDatabase.open(factory: databaseFactoryFfi, path: legacyPath);
      addTearDown(upgraded.close);
      final repo = AthleteRepository(upgraded, storage);

      expect(await upgraded.getVersion(), 2);
      final ali = (await repo.getAthlete(1))!;
      expect((ali.firstName, ali.lastName, ali.phone), ('Ali', 'Reza   Ahmadi', '0912'));
      expect(ali.latestWeightKg, 80);
      final sara = (await repo.getAthlete(2))!;
      expect((sara.firstName, sara.lastName), ('Sara', ''));

      final record = (await repo.measurementsOf(1)).single;
      expect(record[MeasureField.weight], 80);
      expect(record[MeasureField.height], 180);
      expect(record.recordedAt, DateTime.fromMillisecondsSinceEpoch(1000));
      expect(await repo.measurementsOf(2), isEmpty);

      expect((await repo.attachmentsOf(1)).single.originalName, 'plan.pdf');
      expect((await upgraded.query('athletes', columns: ['age'], where: 'id = 1')).single['age'], 25);
    });

    test('upgraded athletes can be edited and new check-ins added', () async {
      final upgraded = await AppDatabase.open(factory: databaseFactoryFfi, path: legacyPath);
      addTearDown(upgraded.close);
      final repo = AthleteRepository(upgraded, storage);
      final sara = (await repo.getAthlete(2))!;

      await repo.saveAthlete(Athlete(
        id: 2,
        firstName: 'Sara',
        lastName: 'Ahmadi',
        createdAt: sara.createdAt,
        updatedAt: DateTime.now(),
      ));
      await repo.saveMeasurement(newMeasurement(2, DateTime(2026, 12, 1), weight: 62));

      expect((await repo.getAthlete(2))!.fullName, 'Sara Ahmadi');
      expect((await repo.getAthlete(2))!.latestWeightKg, 62);
    });
  });

  test('splitFullName splits on the first whitespace', () {
    expect(AppDatabase.splitFullName('Ali Reza Ahmadi'), ('Ali', 'Reza Ahmadi'));
    expect(AppDatabase.splitFullName('علی کریمی'), ('علی', 'کریمی'));
    expect(AppDatabase.splitFullName(' Sara '), ('Sara', ''));
  });
}
