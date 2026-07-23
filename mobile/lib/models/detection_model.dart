/// Represents a single monkey-detection event.
///
/// [imageUrl] already carries the server's cache-busting `?v=` query param.
/// [localImagePath] is filled in by the app once the image has been
/// downloaded to on-device storage (see ImageStorageService) so history can
/// still render when the Raspberry Pi / backend is offline.
class DetectionModel {
  final String id;
  final String? deviceId;
  final String? deviceName;
  final String? farmerId;
  final String? farmName;
  final String objectName;
  final double confidence;
  final DateTime detectionDate;
  final String detectionTime;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int detectionDurationSec;
  final String alarmStatus;
  final String smsStatus;
  final String telegramStatus;
  final String pushStatus;
  final String cloudBackupStatus;
  final double? latitude;
  final double? longitude;
  final String? imageUrl;
  final String? imageFilename;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? localImagePath;

  const DetectionModel({
    required this.id,
    this.deviceId,
    this.deviceName,
    this.farmerId,
    this.farmName,
    required this.objectName,
    required this.confidence,
    required this.detectionDate,
    required this.detectionTime,
    required this.startedAt,
    this.endedAt,
    required this.detectionDurationSec,
    required this.alarmStatus,
    required this.smsStatus,
    required this.telegramStatus,
    required this.pushStatus,
    required this.cloudBackupStatus,
    this.latitude,
    this.longitude,
    this.imageUrl,
    this.imageFilename,
    required this.createdAt,
    required this.updatedAt,
    this.localImagePath,
  });

  factory DetectionModel.fromJson(Map<String, dynamic> json) {
    return DetectionModel(
      id: json['id'] as String,
      deviceId: json['device_id'] as String?,
      deviceName: json['device_name'] as String?,
      farmerId: json['farmer_id'] as String?,
      farmName: json['farm_name'] as String?,
      objectName: json['object_name'] as String? ?? 'monkey',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      detectionDate: DateTime.tryParse(json['detection_date'] as String? ?? '') ?? DateTime.now(),
      detectionTime: json['detection_time'] as String? ?? '',
      startedAt: DateTime.tryParse(json['started_at'] as String? ?? '') ?? DateTime.now(),
      endedAt: json['ended_at'] != null ? DateTime.tryParse(json['ended_at'] as String) : null,
      detectionDurationSec: json['detection_duration_sec'] as int? ?? 0,
      alarmStatus: json['alarm_status'] as String? ?? 'none',
      smsStatus: json['sms_status'] as String? ?? 'pending',
      telegramStatus: json['telegram_status'] as String? ?? 'pending',
      pushStatus: json['push_status'] as String? ?? 'pending',
      cloudBackupStatus: json['cloud_backup_status'] as String? ?? 'pending',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      imageUrl: json['image_url'] as String?,
      imageFilename: json['image_filename'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'device_id': deviceId,
        'device_name': deviceName,
        'farmer_id': farmerId,
        'farm_name': farmName,
        'object_name': objectName,
        'confidence': confidence,
        'detection_date': detectionDate.toIso8601String(),
        'detection_time': detectionTime,
        'started_at': startedAt.toIso8601String(),
        'ended_at': endedAt?.toIso8601String(),
        'detection_duration_sec': detectionDurationSec,
        'alarm_status': alarmStatus,
        'sms_status': smsStatus,
        'telegram_status': telegramStatus,
        'push_status': pushStatus,
        'cloud_backup_status': cloudBackupStatus,
        'latitude': latitude,
        'longitude': longitude,
        'image_url': imageUrl,
        'image_filename': imageFilename,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'local_image_path': localImagePath,
      };

  /// Reconstructs a [DetectionModel] from the local SQLite cache row
  /// (see DatabaseService), which stores the same fields as toJson().
  factory DetectionModel.fromLocalRow(Map<String, dynamic> row) {
    final model = DetectionModel.fromJson(row);
    return model.copyWith(localImagePath: row['local_image_path'] as String?);
  }

  DetectionModel copyWith({String? localImagePath}) {
    return DetectionModel(
      id: id,
      deviceId: deviceId,
      deviceName: deviceName,
      farmerId: farmerId,
      farmName: farmName,
      objectName: objectName,
      confidence: confidence,
      detectionDate: detectionDate,
      detectionTime: detectionTime,
      startedAt: startedAt,
      endedAt: endedAt,
      detectionDurationSec: detectionDurationSec,
      alarmStatus: alarmStatus,
      smsStatus: smsStatus,
      telegramStatus: telegramStatus,
      pushStatus: pushStatus,
      cloudBackupStatus: cloudBackupStatus,
      latitude: latitude,
      longitude: longitude,
      imageUrl: imageUrl,
      imageFilename: imageFilename,
      createdAt: createdAt,
      updatedAt: updatedAt,
      localImagePath: localImagePath ?? this.localImagePath,
    );
  }

  int get confidencePercent => (confidence * 100).round();
}
