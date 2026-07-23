import '../constants/api_constants.dart';
import '../models/detection_model.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';
import '../services/image_storage_service.dart';

class DetectionRepository {
  final ApiService _api = ApiService.instance;
  final DatabaseService _db = DatabaseService.instance;
  final ImageStorageService _images = ImageStorageService.instance;

  /// Fetches the newest detection from the server. Returns null if there are
  /// no detections yet.
  Future<DetectionModel?> fetchLatest({String? deviceId}) async {
    final data = await _api.get<Map<String, dynamic>?>(
      ApiConstants.detectionsLatest,
      (d) => d as Map<String, dynamic>?,
      query: deviceId != null ? {'device_id': deviceId} : null,
    );
    final raw = data?['detection'] as Map<String, dynamic>?;
    if (raw == null) return null;
    return DetectionModel.fromJson(raw);
  }

  /// Downloads + persists the image locally, and upserts the detection into
  /// the offline SQLite cache (keyed by id, so this can never duplicate a
  /// history row). Returns the detection with `localImagePath` populated.
  Future<DetectionModel> cacheDetectionLocally(DetectionModel detection) async {
    var withImage = detection;
    if (detection.imageUrl != null) {
      try {
        final localPath = await _images.downloadAndSave(detectionId: detection.id, imageUrl: detection.imageUrl!);
        withImage = detection.copyWith(localImagePath: localPath);
      } catch (_) {
        // Keep the detection even if the image download failed (e.g. offline);
        // it will be retried the next time this id is seen.
      }
    }
    await _db.upsert(withImage);
    return withImage;
  }

  Future<List<DetectionModel>> fetchHistory({
    int page = 1,
    int perPage = 20,
    String? search,
    String? dateFrom,
    String? dateTo,
    double? minConfidence,
  }) async {
    final list = await _api.get<List<dynamic>>(
      ApiConstants.detections,
      (d) => d as List<dynamic>,
      query: {
        'page': page,
        'per_page': perPage,
        if (search != null && search.isNotEmpty) 'search': search,
        if (dateFrom != null) 'date_from': dateFrom,
        if (dateTo != null) 'date_to': dateTo,
        if (minConfidence != null) 'min_confidence': minConfidence,
      },
    );
    final detections = list.map((e) => DetectionModel.fromJson(e as Map<String, dynamic>)).toList();
    if (page == 1) {
      await _db.upsertAll(detections);
    }
    return detections;
  }

  Future<List<DetectionModel>> getOfflineHistory({int limit = 100}) => _db.getHistory(limit: limit);

  Future<void> deleteDetection(String id) async {
    await _api.delete<void>('${ApiConstants.detections}/$id', (_) {});
    await _db.delete(id);
  }

  Future<void> deleteAllDetections() async {
    await _api.delete<void>(ApiConstants.detections, (_) {});
    await _db.deleteAll();
    await _images.deleteAll();
  }
}
