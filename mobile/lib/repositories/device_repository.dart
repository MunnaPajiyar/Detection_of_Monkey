import '../constants/api_constants.dart';
import '../models/device_model.dart';
import '../services/api_service.dart';

class DeviceRepository {
  final ApiService _api = ApiService.instance;

  Future<List<DeviceModel>> listDevices() async {
    final list = await _api.get<List<dynamic>>(ApiConstants.devices, (d) => d as List<dynamic>);
    return list.map((e) => DeviceModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> updateDeviceSettings(
    int deviceId, {
    double? confidenceThreshold,
    int? alarmDisappearTimeoutSec,
    String? alarmSource,
    int? alarmVolume,
  }) async {
    await _api.patch<void>(
      '${ApiConstants.devices}/$deviceId',
      (_) {},
      body: {
        if (confidenceThreshold != null) 'confidence_threshold': confidenceThreshold,
        if (alarmDisappearTimeoutSec != null) 'alarm_disappear_timeout_sec': alarmDisappearTimeoutSec,
        if (alarmSource != null) 'alarm_source': alarmSource,
        if (alarmVolume != null) 'alarm_volume': alarmVolume,
      },
    );
  }
}
