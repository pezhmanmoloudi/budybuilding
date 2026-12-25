import 'package:sqflite/sqflite.dart';

import '../services/file_storage.dart';
import 'models.dart';

class AthleteRepository {
  AthleteRepository(this._db, this._storage);

  final Database _db;
  final FileStorage _storage;

  Future<List<Athlete>> listAthletes() async {
    final rows = await _db.query('athletes', orderBy: 'created_at DESC, id DESC');
    return rows.map(Athlete.fromMap).toList();
  }

  Future<Athlete?> getAthlete(int id) async {
    final rows = await _db.query('athletes', where: 'id = ?', whereArgs: [id], limit: 1);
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

  Future<int> saveAthlete(
    Athlete athlete, {
    List<Attachment> added = const [],
    List<Attachment> removed = const [],
  }) async {
    final athleteId = await _db.transaction((txn) async {
      final values = athlete.toMap();
      final existingId = athlete.id;
      final id = existingId ?? await txn.insert('athletes', values);
      if (existingId != null) {
        await txn.update('athletes', values, where: 'id = ?', whereArgs: [existingId]);
      }
      for (final attachment in added) {
        await txn.insert('attachments', attachment.toMap(athleteId: id));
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
    return athleteId;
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
