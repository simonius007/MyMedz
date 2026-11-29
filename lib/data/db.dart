import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';

/// Lokale SQLite-Datenbank. Alle Daten bleiben auf dem Gerät.
class AppDatabase {
  AppDatabase._(this.db);
  final Database db;

  static AppDatabase? _instance;

  static Future<AppDatabase> open() async {
    if (_instance != null) return _instance!;
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      p.join(dir, 'mymedz.db'),
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, v) async {
        await db.execute('''
          CREATE TABLE profiles(
            id TEXT PRIMARY KEY, name TEXT NOT NULL, color INTEGER NOT NULL, emoji TEXT)''');
        await db.execute('''
          CREATE TABLE medications(
            id TEXT PRIMARY KEY,
            profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
            name TEXT NOT NULL, ingredient TEXT, strength TEXT, form TEXT NOT NULL,
            color INTEGER NOT NULL, label TEXT, notes TEXT, schedule TEXT NOT NULL,
            stock REAL, refill_threshold REAL, max_daily REAL, max_period REAL,
            max_period_days INTEGER, min_hours REAL, archived INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL, track_from INTEGER NOT NULL,
            leaflet_path TEXT, info_json TEXT)''');
        await db.execute('''
          CREATE TABLE logs(
            id TEXT PRIMARY KEY,
            medication_id TEXT NOT NULL REFERENCES medications(id) ON DELETE CASCADE,
            profile_id TEXT NOT NULL,
            scheduled_at INTEGER, taken_at INTEGER, status TEXT NOT NULL,
            dose REAL NOT NULL, note TEXT, ack INTEGER NOT NULL DEFAULT 0)''');
        await db.execute('CREATE INDEX idx_logs_med ON logs(medication_id, scheduled_at)');
        await db.execute('CREATE INDEX idx_logs_profile ON logs(profile_id, scheduled_at)');
        await db.execute(
          'CREATE UNIQUE INDEX idx_logs_unique ON logs(medication_id, scheduled_at) WHERE scheduled_at IS NOT NULL',
        );
      },
    );
    return _instance = AppDatabase._(db);
  }

  // ---------- Profile ----------
  Future<List<Profile>> profiles() async =>
      (await db.query('profiles', orderBy: 'rowid')).map(Profile.fromMap).toList();

  Future<void> upsertProfile(Profile p) async {
    // Kein REPLACE: das würde per ON DELETE CASCADE die Medikamente löschen.
    final n = await db.update('profiles', p.toMap(), where: 'id = ?', whereArgs: [p.id]);
    if (n == 0) await db.insert('profiles', p.toMap());
  }

  Future<void> deleteProfile(String id) async {
    await db.delete('logs', where: 'profile_id = ?', whereArgs: [id]);
    await db.delete('profiles', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- Medikamente ----------
  Future<List<Medication>> medications({String? profileId}) async {
    final rows = await db.query(
      'medications',
      where: profileId == null ? null : 'profile_id = ?',
      whereArgs: profileId == null ? null : [profileId],
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(Medication.fromMap).toList();
  }

  Future<Medication?> medication(String id) async {
    final rows = await db.query('medications', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Medication.fromMap(rows.first);
  }

  Future<void> upsertMedication(Medication m) async {
    // UPDATE statt REPLACE, damit ON DELETE CASCADE die Logs nicht löscht.
    final n = await db.update('medications', m.toMap(), where: 'id = ?', whereArgs: [m.id]);
    if (n == 0) await db.insert('medications', m.toMap());
  }

  Future<void> deleteMedication(String id) => db.delete('medications', where: 'id = ?', whereArgs: [id]);

  // ---------- Logs ----------
  Future<List<DoseLog>> logs({String? profileId, String? medicationId, DateTime? from, DateTime? to}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (profileId != null) {
      where.add('profile_id = ?');
      args.add(profileId);
    }
    if (medicationId != null) {
      where.add('medication_id = ?');
      args.add(medicationId);
    }
    if (from != null) {
      where.add('COALESCE(scheduled_at, taken_at) >= ?');
      args.add(from.millisecondsSinceEpoch);
    }
    if (to != null) {
      where.add('COALESCE(scheduled_at, taken_at) < ?');
      args.add(to.millisecondsSinceEpoch);
    }
    final rows = await db.query(
      'logs',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args,
      orderBy: 'COALESCE(scheduled_at, taken_at) DESC',
    );
    return rows.map(DoseLog.fromMap).toList();
  }

  Future<DoseLog?> logFor(String medicationId, DateTime scheduledAt) async {
    final rows = await db.query(
      'logs',
      where: 'medication_id = ? AND scheduled_at = ?',
      whereArgs: [medicationId, scheduledAt.millisecondsSinceEpoch],
    );
    return rows.isEmpty ? null : DoseLog.fromMap(rows.first);
  }

  Future<void> upsertLog(DoseLog l) async {
    if (l.scheduledAt != null) {
      await db.delete(
        'logs',
        where: 'medication_id = ? AND scheduled_at = ? AND id != ?',
        whereArgs: [l.medicationId, l.scheduledAt!.millisecondsSinceEpoch, l.id],
      );
    }
    await db.insert('logs', l.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> insertMissedIgnore(DoseLog l) =>
      db.insert('logs', l.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);

  Future<void> deleteLog(String id) => db.delete('logs', where: 'id = ?', whereArgs: [id]);

  // ---------- Export / Import ----------
  Future<Map<String, dynamic>> exportAll() async => {
    'profiles': await db.query('profiles'),
    'medications': await db.query('medications'),
    'logs': await db.query('logs'),
  };

  /// Importiert Daten. [replace] = vorher alles löschen, sonst zusammenführen (gleiche IDs werden überschrieben).
  Future<void> importAll(Map<String, dynamic> data, {required bool replace}) async {
    await db.transaction((txn) async {
      if (replace) {
        await txn.delete('logs');
        await txn.delete('medications');
        await txn.delete('profiles');
      }
      for (final r in (data['profiles'] as List)) {
        final p = Map<String, Object?>.from(r as Map);
        final n = await txn.update('profiles', p, where: 'id = ?', whereArgs: [p['id']]);
        if (n == 0) await txn.insert('profiles', p);
      }
      for (final r in (data['medications'] as List)) {
        final m = Map<String, Object?>.from(r as Map);
        m.remove('leaflet_path'); // Dateipfade sind gerätespezifisch
        final n = await txn.update('medications', m, where: 'id = ?', whereArgs: [m['id']]);
        if (n == 0) await txn.insert('medications', m);
      }
      for (final r in (data['logs'] as List)) {
        final l = Map<String, Object?>.from(r as Map);
        if (l['scheduled_at'] != null) {
          await txn.delete(
            'logs',
            where: 'medication_id = ? AND scheduled_at = ? AND id != ?',
            whereArgs: [l['medication_id'], l['scheduled_at'], l['id']],
          );
        }
        await txn.insert('logs', l, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}
