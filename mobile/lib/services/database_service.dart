import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/detection_model.dart';

/// Local SQLite cache of detection history, so History/Dashboard keep working
/// (with previously-downloaded images) when the Raspberry Pi / backend is
/// offline. `detection_id` is the primary key, so re-inserting the same
/// detection (e.g. re-fetched from a `/detections` list refresh) is an
/// UPSERT, never a duplicate row.
class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<void> init() async {
    if (_db != null) return;
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dbPath, 'monkey_detection.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE detections (
            detection_id TEXT PRIMARY KEY,
            device_id TEXT,
            device_name TEXT,
            farmer_id TEXT,
            farm_name TEXT,
            object_name TEXT,
            confidence REAL,
            detection_date TEXT,
            detection_time TEXT,
            started_at TEXT,
            ended_at TEXT,
            detection_duration_sec INTEGER,
            alarm_status TEXT,
            sms_status TEXT,
            telegram_status TEXT,
            push_status TEXT,
            cloud_backup_status TEXT,
            image_url TEXT,
            image_filename TEXT,
            local_image_path TEXT,
            created_at TEXT,
            updated_at TEXT
          )
        ''');
        await db.execute('CREATE INDEX idx_detections_created_at ON detections (created_at DESC)');
      },
    );
  }

  Database get _database {
    final db = _db;
    if (db == null) throw StateError('DatabaseService.init() must be called before use');
    return db;
  }

  Map<String, dynamic> _toRow(DetectionModel d) => {
        'detection_id': d.id,
        'device_id': d.deviceId,
        'device_name': d.deviceName,
        'farmer_id': d.farmerId,
        'farm_name': d.farmName,
        'object_name': d.objectName,
        'confidence': d.confidence,
        'detection_date': d.detectionDate.toIso8601String(),
        'detection_time': d.detectionTime,
        'started_at': d.startedAt.toIso8601String(),
        'ended_at': d.endedAt?.toIso8601String(),
        'detection_duration_sec': d.detectionDurationSec,
        'alarm_status': d.alarmStatus,
        'sms_status': d.smsStatus,
        'telegram_status': d.telegramStatus,
        'push_status': d.pushStatus,
        'cloud_backup_status': d.cloudBackupStatus,
        'image_url': d.imageUrl,
        'image_filename': d.imageFilename,
        'local_image_path': d.localImagePath,
        'created_at': d.createdAt.toIso8601String(),
        'updated_at': d.updatedAt.toIso8601String(),
      };

  DetectionModel _fromRow(Map<String, dynamic> row) {
    return DetectionModel.fromJson({
      'id': row['detection_id'],
      'device_id': row['device_id'],
      'device_name': row['device_name'],
      'farmer_id': row['farmer_id'],
      'farm_name': row['farm_name'],
      'object_name': row['object_name'],
      'confidence': row['confidence'],
      'detection_date': row['detection_date'],
      'detection_time': row['detection_time'],
      'started_at': row['started_at'],
      'ended_at': row['ended_at'],
      'detection_duration_sec': row['detection_duration_sec'],
      'alarm_status': row['alarm_status'],
      'sms_status': row['sms_status'],
      'telegram_status': row['telegram_status'],
      'push_status': row['push_status'],
      'cloud_backup_status': row['cloud_backup_status'],
      'image_url': row['image_url'],
      'image_filename': row['image_filename'],
      'created_at': row['created_at'],
      'updated_at': row['updated_at'],
    }).copyWith(localImagePath: row['local_image_path'] as String?);
  }

  /// Insert or update; keyed on detection_id so the same detection can never
  /// appear twice regardless of how many times it is synced from the server.
  Future<void> upsert(DetectionModel detection) async {
    await _database.insert('detections', _toRow(detection), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> upsertAll(List<DetectionModel> detections) async {
    final batch = _database.batch();
    for (final d in detections) {
      batch.insert('detections', _toRow(d), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<List<DetectionModel>> getHistory({int limit = 100, int offset = 0}) async {
    final rows = await _database.query(
      'detections',
      orderBy: 'created_at DESC',
      limit: limit,
      offset: offset,
    );
    return rows.map(_fromRow).toList();
  }

  Future<DetectionModel?> getLatest() async {
    final rows = await _database.query('detections', orderBy: 'created_at DESC', limit: 1);
    if (rows.isEmpty) return null;
    return _fromRow(rows.first);
  }

  Future<void> delete(String detectionId) async {
    await _database.delete('detections', where: 'detection_id = ?', whereArgs: [detectionId]);
  }

  Future<void> deleteAll() async {
    await _database.delete('detections');
  }

  Future<int> count() async {
    final result = await _database.rawQuery('SELECT COUNT(*) as c FROM detections');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
