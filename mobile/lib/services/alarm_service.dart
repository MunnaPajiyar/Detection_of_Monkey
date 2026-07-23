import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_vibrate/flutter_vibrate.dart';

/// Plays the mobile device's own alarm sound (looped) and vibrates —
/// used when Alarm Source is "Mobile Alarm" or "Both", and always for the
/// short attention-getting buzz on the full-screen detection alert.
class AlarmService {
  AlarmService._();
  static final AlarmService instance = AlarmService._();

  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;

  bool get isPlaying => _isPlaying;

  Future<void> startLoopingAlarm({int volumePercent = 80}) async {
    if (_isPlaying) return;
    _isPlaying = true;
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume((volumePercent.clamp(0, 100)) / 100);
      await _player.play(AssetSource('sounds/alarm.mp3'));
    } catch (_) {
      // Missing/unsupported audio asset must never crash the detection flow.
      _isPlaying = false;
    }
  }

  Future<void> stopAlarm() async {
    if (!_isPlaying) return;
    _isPlaying = false;
    await _player.stop();
  }

  Future<void> vibrateAlert({bool enabled = true}) async {
    if (!enabled) return;
    try {
      if (await Vibrate.canVibrate) {
        Vibrate.feedback(FeedbackType.heavy);
      }
    } catch (_) {
      // Vibration not supported on this device/platform — safe to ignore.
    }
  }

  Future<void> dispose() async {
    await _player.dispose();
  }
}
