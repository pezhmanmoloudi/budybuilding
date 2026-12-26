import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static const fileName = 'budybuling.db';
  static const schemaVersion = 6;

  static final _whitespace = RegExp(r'\s+');

  static Future<Database> open({DatabaseFactory? factory, String? path}) async {
    final dbFactory = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await dbFactory.getDatabasesPath(), fileName);
    return dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _createSchema,
        onUpgrade: _upgradeSchema,
      ),
    );
  }

  static Future<void> _createSchema(Database db, int version) async {
    await _createV1(db);
    await _migrateToV2(db);
    await _migrateToV3(db);
    await _migrateToV4(db);
    await _migrateToV5(db);
    await _migrateToV6(db);
  }

  static Future<void> _upgradeSchema(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) await _migrateToV2(db);
    if (oldVersion < 3) await _migrateToV3(db);
    if (oldVersion < 4) await _migrateToV4(db);
    if (oldVersion < 5) await _migrateToV5(db);
    if (oldVersion < 6) await _migrateToV6(db);
  }

  static Future<void> _createV1(Database db) async {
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
  }

  // Additive only: rebuilding athletes with foreign keys on would cascade-delete attachments.
  static Future<void> _migrateToV2(Database db) async {
    await db.execute("ALTER TABLE athletes ADD COLUMN first_name TEXT NOT NULL DEFAULT ''");
    await db.execute("ALTER TABLE athletes ADD COLUMN last_name TEXT NOT NULL DEFAULT ''");
    final rows = await db.query('athletes', columns: ['id', 'full_name']);
    for (final row in rows) {
      final (first, last) = splitFullName(row['full_name'] as String);
      await db.update(
        'athletes',
        {'first_name': first, 'last_name': last},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
    await db.execute('''
      CREATE TABLE measurements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        athlete_id INTEGER NOT NULL,
        recorded_at INTEGER NOT NULL,
        weight_kg REAL,
        height_cm REAL,
        chest_cm REAL,
        shoulders_cm REAL,
        waist_cm REAL,
        hips_cm REAL,
        arm_cm REAL,
        forearm_cm REAL,
        thigh_cm REAL,
        calf_cm REAL,
        body_fat_pct REAL,
        notes TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        FOREIGN KEY (athlete_id) REFERENCES athletes (id) ON DELETE CASCADE
      )
    ''');
    await db.execute('CREATE INDEX idx_measurements_athlete ON measurements (athlete_id, recorded_at)');
    await db.execute('''
      INSERT INTO measurements (athlete_id, recorded_at, weight_kg, height_cm, created_at, updated_at)
      SELECT id, created_at, weight_kg, height_cm, created_at, updated_at
      FROM athletes
      WHERE weight_kg IS NOT NULL OR height_cm IS NOT NULL
    ''');
  }

  static Future<void> _migrateToV3(Database db) async {
    await db.execute(
        'ALTER TABLE attachments ADD COLUMN measurement_id INTEGER REFERENCES measurements (id) ON DELETE CASCADE');
    await db.execute('CREATE INDEX idx_attachments_measurement ON attachments (measurement_id)');
    final owners = await db.rawQuery('''
      SELECT DISTINCT a.id, a.created_at, a.updated_at
      FROM athletes a JOIN attachments t ON t.athlete_id = a.id
      WHERE t.measurement_id IS NULL
    ''');
    for (final owner in owners) {
      final athleteId = owner['id'] as int;
      final oldest = await db.query(
        'measurements',
        columns: ['id'],
        where: 'athlete_id = ?',
        whereArgs: [athleteId],
        orderBy: 'recorded_at ASC, id ASC',
        limit: 1,
      );
      final measurementId = oldest.isNotEmpty
          ? oldest.first['id'] as int
          : await db.insert('measurements', {
              'athlete_id': athleteId,
              'recorded_at': owner['created_at'],
              'created_at': owner['created_at'],
              'updated_at': owner['updated_at'],
            });
      await db.update(
        'attachments',
        {'measurement_id': measurementId},
        where: 'athlete_id = ? AND measurement_id IS NULL',
        whereArgs: [athleteId],
      );
    }
  }

  // Existing check-ins get their date as title so they pass the required-title check.
  static Future<void> _migrateToV4(Database db) async {
    await db.execute("ALTER TABLE measurements ADD COLUMN title TEXT NOT NULL DEFAULT ''");
    await db.execute('''
      UPDATE measurements
      SET title = strftime('%Y/%m/%d', recorded_at / 1000, 'unixepoch', 'localtime')
      WHERE title = ''
    ''');
  }

  static Future<void> _migrateToV5(Database db) async {
    await db.execute('ALTER TABLE athletes ADD COLUMN email TEXT');
  }

  static Future<void> _migrateToV6(Database db) async {
    await db.execute('ALTER TABLE measurements ADD COLUMN tuition REAL');
  }

  static (String, String) splitFullName(String fullName) {
    final trimmed = fullName.trim();
    final match = _whitespace.firstMatch(trimmed);
    if (match == null) return (trimmed, '');
    return (trimmed.substring(0, match.start), trimmed.substring(match.end));
  }
}
