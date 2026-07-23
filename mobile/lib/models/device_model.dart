import '../constants/app_constants.dart';

class DeviceModel {
  final int id;
  final String deviceUid;
  final String name;
  final int farmerId;
  final String? farmName;
  final String? ipAddress;
  final bool isOnline;
  final DateTime? lastSeenAt;
  final double confidenceThreshold;
  final int alarmDisappearTimeoutSec;
  final AlarmSource alarmSource;
  final int alarmVolume;
  final bool isActive;

  DeviceModel({
    required this.id,
    required this.deviceUid,
    required this.name,
    required this.farmerId,
    this.farmName,
    this.ipAddress,
    required this.isOnline,
    this.lastSeenAt,
    required this.confidenceThreshold,
    required this.alarmDisappearTimeoutSec,
    required this.alarmSource,
    required this.alarmVolume,
    required this.isActive,
  });

  factory DeviceModel.fromJson(Map<String, dynamic> json) {
    return DeviceModel(
      id: json['id'] as int,
      deviceUid: json['device_uid'] as String? ?? '',
      name: json['name'] as String? ?? '',
      farmerId: json['farmer_id'] as int? ?? 0,
      farmName: json['farm_name'] as String?,
      ipAddress: json['ip_address'] as String?,
      isOnline: json['is_online'] as bool? ?? false,
      lastSeenAt: json['last_seen_at'] != null ? DateTime.tryParse(json['last_seen_at'] as String) : null,
      confidenceThreshold: (json['confidence_threshold'] as num?)?.toDouble() ?? 0.80,
      alarmDisappearTimeoutSec: json['alarm_disappear_timeout_sec'] as int? ?? 3,
      alarmSource: AlarmSourceX.fromString(json['alarm_source'] as String?),
      alarmVolume: json['alarm_volume'] as int? ?? 80,
      isActive: json['is_active'] as bool? ?? true,
    );
  }
}
