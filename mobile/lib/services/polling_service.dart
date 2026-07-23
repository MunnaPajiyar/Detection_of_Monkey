import 'dart:async';

/// Owns a periodic [Timer] that repeatedly invokes [onTick]. Used to poll
/// `/detections/latest` every N seconds (default 2, configurable in
/// Settings) without overlapping requests: a tick is skipped while the
/// previous [onTick] future is still in flight, which also guarantees "no
/// duplicate API requests" even if the network is slow.
class PollingService {
  Timer? _timer;
  bool _busy = false;
  Duration _interval;
  final Future<void> Function() onTick;

  PollingService({required Duration interval, required this.onTick}) : _interval = interval;

  bool get isRunning => _timer != null;

  void start() {
    stop();
    _timer = Timer.periodic(_interval, (_) => _safeTick());
  }

  void updateInterval(Duration interval) {
    _interval = interval;
    if (isRunning) start();
  }

  Future<void> _safeTick() async {
    if (_busy) return;
    _busy = true;
    try {
      await onTick();
    } finally {
      _busy = false;
    }
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() => stop();
}
