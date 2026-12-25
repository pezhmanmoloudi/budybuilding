import 'package:sqflite/sqflite.dart';

import '../services/file_storage.dart';
import 'models.dart';

class AthleteRepository {
  AthleteRepository(this._db, this._storage);

  final Database _db;
  final FileStorage _storage;

  static const _athleteSelect = '''
    SELECT a.*, (
      SELECT m.weight_kg FROM measurements m
      WHERE m.athlete_id = a.id AND m.weight_kg IS NOT NULL
      ORDER BY m.recorded_at DESC, m.id DESC
      LIMIT 1
    ) AS latest_weight_kg
    FROM athletes a
  ''';

  Future<List<Athlete>> listAthletes() async {
    final rows = await _db.rawQuery('$_athleteSelect ORDER BY a.created_at DESC, a.id DESC');
    return rows.map(Athlete.fromMap).toList();
  }

  Future<Athlete?> getAthlete(int id) async {
    final rows = await _db.rawQuery('$_athleteSelect WHERE a.id = ? LIMIT 1', [id]);
    return rows.isEmpty ? null : Athlete.fromMap(rows.first);
  }

  Future<List<Attachment>> attachmentsOf(int athleteId) async {
    final rows = await _db.query(
      'attachments',
      where: 'athlete_id = ?',
      whereArgs: [athleteId],
      orderBy: 'created_at ASC, id ASC',
    );
    return rows.map(Attachment.fromMap).toList();
  }

  Future<List<Measurement>> measurementsOf(int athleteId) async {
    final rows = await _db.query(
      'measurements',
      where: 'athlete_id = ?',
      whereArgs: [athleteId],
      orderBy: 'recorded_at DESC, id DESC',
    );
    return rows.map(Measurement.fromMap).toList();
  }

  Future<int> saveMeasurement(
    Measurement measurement, {
    List<Attachment> added = const [],
    List<Attachment> removed = const [],
  }) async {
    final measurementId = await _db.transaction((txn) async {
      final values = measurement.toMap();
      final existingId = measurement.id;
      final id = existingId ?? await txn.insert('measurements', values);
      if (existingId != null) {
        await txn.update('measurements', values, where: 'id = ?', whereArgs: [existingId]);
      }
      for (final attachment in added) {
        await txn.insert('attachments', attachment.toMap(athleteId: measurement.athleteId, measurementId: id));
      }
      for (final attachment in removed) {
        if (attachment.id != null) {
          await txn.delete('attachments', where: 'id = ?', whereArgs: [attachment.id]);
        }
      }
      return id;
    });
    for (final attachment in removed) {
      await _storage.delete(attachment.relPath);
    }
    return measurementId;
  }

  Future<void> deleteMeasurements(Iterable<int> ids) async {
    final idList = ids.toList();
    if (idList.isEmpty) return;
    final placeholders = List.filled(idList.length, '?').join(', ');
    final rows = await _db.query(
      'attachments',
      columns: ['rel_path'],
      where: 'measurement_id IN ($placeholders)',
      whereArgs: idList,
    );
    await _db.delete('measurements', where: 'id IN ($placeholders)', whereArgs: idList);
    for (final row in rows) {
      await _storage.delete(row['rel_path'] as String);
    }
  }

  Future<int> saveAthlete(Athlete athlete) async {
    final values = athlete.toMap();
    final existingId = athlete.id;
    if (existingId == null) return _db.insert('athletes', values);
    await _db.update('athletes', values, where: 'id = ?', whereArgs: [existingId]);
    return existingId;
  }

  Future<void> deleteAthletes(Iterable<int> ids) async {
    final idList = ids.toList();
    if (idList.isEmpty) return;
    final placeholders = List.filled(idList.length, '?').join(', ');
    final rows = await _db.query(
      'attachments',
      columns: ['rel_path'],
      where: 'athlete_id IN ($placeholders)',
      whereArgs: idList,
    );
    await _db.delete('athletes', where: 'id IN ($placeholders)', whereArgs: idList);
    for (final row in rows) {
      await _storage.delete(row['rel_path'] as String);
    }
  }
}
