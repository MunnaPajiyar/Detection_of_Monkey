import 'package:flutter/material.dart';
import '../models/analytics_model.dart';
import '../repositories/analytics_repository.dart';

class AnalyticsProvider extends ChangeNotifier {
  final AnalyticsRepository _repo = AnalyticsRepository();

  AnalyticsSummary summary = AnalyticsSummary.empty();
  List<DailyTrendPoint> trends = [];
  List<PeakHourPoint> peakHours = [];
  List<AlarmBreakdownPoint> alarmBreakdown = [];

  bool isLoading = false;
  String? errorMessage;

  Future<void> loadAll() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _repo.fetchSummary(),
        _repo.fetchTrends(),
        _repo.fetchPeakHours(),
        _repo.fetchAlarmBreakdown(),
      ]);
      summary = results[0] as AnalyticsSummary;
      trends = results[1] as List<DailyTrendPoint>;
      peakHours = results[2] as List<PeakHourPoint>;
      alarmBreakdown = results[3] as List<AlarmBreakdownPoint>;
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
