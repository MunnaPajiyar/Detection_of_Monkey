import 'dart:async';
import 'package:flutter/material.dart';
import '../services/connectivity_service.dart';

class ConnectivityProvider extends ChangeNotifier {
  final ConnectivityService _service = ConnectivityService.instance;
  StreamSubscription<bool>? _subscription;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  Future<void> init() async {
    _isOnline = await _service.isOnline();
    notifyListeners();
    _subscription = _service.onStatusChange.listen((online) {
      if (online != _isOnline) {
        _isOnline = online;
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
