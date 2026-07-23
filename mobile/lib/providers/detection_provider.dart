import 'package:flutter/material.dart';
import '../models/detection_model.dart';
import '../models/settings_model.dart';
import '../repositories/detection_repository.dart';
import '../services/alarm_service.dart';
import '../services/notification_service.dart';
import '../services/polling_service.dart';
import '../services/preferences_service.dart';

enum DashboardLoadState { idle, loading, loaded, error }

/// Owns the live-detection polling loop and is the single source of truth
/// for "what is the newest detection right now" across the whole app.
///
/// THE CRITICAL BUG FIX lives here: [_handleServerDetection] only treats a
/// poll result as "new" when its `id` differs from the last id we already
/// processed (persisted across app restarts via PreferencesService). Only
/// then do we download the image, replace [latestDetection], prepend to
/// [history], and fire notifications/alarm/vibration — so the same
/// detection can never be re-shown as "new" or duplicated in history, and a
/// genuinely new detection can never be masked by a stale cached image.
class DetectionProvider extends ChangeNotifier {
  final DetectionRepository _repo = DetectionRepository();
  final PreferencesService _prefs = PreferencesService.instance;

  PollingService? _polling;

  DetectionModel? latestDetection;
  final List<DetectionModel> history = [];
  DashboardLoadState state = DashboardLoadState.idle;
  String? errorMessage;

  bool isMobileAlarmActive = false;

  /// Set right before a genuinely new detection is processed; the Dashboard
  /// screen listens for this to push the full-screen alert, then calls
  /// [clearPendingAlert].
  DetectionModel? pendingAlert;

  Future<void> loadInitial() async {
    state = DashboardLoadState.loading;
    notifyListeners();
    try {
      history
        ..clear()
        ..addAll(await _repo.getOfflineHistory(limit: 50));
      if (history.isNotEmpty) latestDetection = history.first;

      final serverLatest = await _repo.fetchLatest();
      if (serverLatest != null) {
        await _handleServerDetection(serverLatest, notify: false, silentIfSeen: true);
      }
      state = DashboardLoadState.loaded;
    } catch (e) {
      state = history.isEmpty ? DashboardLoadState.error : DashboardLoadState.loaded;
      errorMessage = e.toString();
    }
    notifyListeners();
  }

  /// Starts (or restarts, if already running) the 2s-default polling loop.
  void startPolling(SettingsModel settings) {
    _polling?.dispose();
    _polling = PollingService(
      interval: Duration(seconds: settings.refreshIntervalSec),
      onTick: () => _poll(settings),
    )..start();
  }

  void updatePollingInterval(int seconds) {
    _polling?.updateInterval(Duration(seconds: seconds));
  }

  void stopPolling() {
    _polling?.dispose();
    _polling = null;
  }

  Future<void> refreshNow(SettingsModel settings) => _poll(settings);

  Future<void> _poll(SettingsModel settings) async {
    try {
      final serverLatest = await _repo.fetchLatest();
      if (serverLatest == null) return;
      await _handleServerDetection(serverLatest, notify: true, settings: settings);
    } catch (_) {
      // Network hiccup / Pi offline — silently retried on the next tick.
    }
  }

  Future<void> _handleServerDetection(
    DetectionModel serverDetection, {
    required bool notify,
    SettingsModel? settings,
    bool silentIfSeen = false,
  }) async {
    final lastSeenId = await _prefs.getLastSeenDetectionId();
    if (lastSeenId == serverDetection.id) {
      return; // Nothing new — this is what prevents duplicate handling / re-alerting.
    }

    final cached = await _repo.cacheDetectionLocally(serverDetection);
    latestDetection = cached;
    history.removeWhere((d) => d.id == cached.id);
    history.insert(0, cached);
    await _prefs.setLastSeenDetectionId(cached.id);

    if (!silentIfSeen) {
      pendingAlert = cached;
      if (settings?.notificationsEnabled ?? true) {
        await NotificationService.instance.showDetectionAlert(cached);
      }
      if (settings?.vibrationEnabled ?? true) {
        await AlarmService.instance.vibrateAlert();
      }
      if (settings?.mobileAlarmEnabled ?? false) {
        await triggerMobileAlarm(volumePercent: settings?.alarmVolume ?? 80);
      }
    }

    if (notify) notifyListeners();
  }

  Future<void> triggerMobileAlarm({int volumePercent = 80}) async {
    isMobileAlarmActive = true;
    notifyListeners();
    await AlarmService.instance.startLoopingAlarm(volumePercent: volumePercent);
  }

  Future<void> stopMobileAlarm() async {
    await AlarmService.instance.stopAlarm();
    isMobileAlarmActive = false;
    notifyListeners();
  }

  void clearPendingAlert() {
    pendingAlert = null;
  }

  Future<void> loadMoreHistory({int page = 1}) async {
    try {
      final items = await _repo.fetchHistory(page: page);
      if (page == 1) {
        history
          ..clear()
          ..addAll(items);
      } else {
        history.addAll(items);
      }
      notifyListeners();
    } catch (_) {
      // Offline: keep whatever is already cached in `history`.
    }
  }

  Future<void> deleteDetection(String id) async {
    await _repo.deleteDetection(id);
    history.removeWhere((d) => d.id == id);
    if (latestDetection?.id == id) {
      latestDetection = history.isNotEmpty ? history.first : null;
    }
    notifyListeners();
  }

  Future<void> deleteAllHistory() async {
    await _repo.deleteAllDetections();
    history.clear();
    latestDetection = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _polling?.dispose();
    super.dispose();
  }
}
