import '../constants/api_constants.dart';
import '../models/analytics_model.dart';
import '../services/api_service.dart';

class AnalyticsRepository {
  final ApiService _api = ApiService.instance;

  Future<AnalyticsSummary> fetchSummary() async {
    final data = await _api.get<Map<String, dynamic>>(ApiConstants.analyticsSummary, (d) => d as Map<String, dynamic>);
    return AnalyticsSummary.fromJson(data);
  }

  Future<List<DailyTrendPoint>> fetchTrends({int days = 30}) async {
    final list = await _api.get<List<dynamic>>(
      ApiConstants.analyticsTrends,
      (d) => d as List<dynamic>,
      query: {'days': days},
    );
    return list.map((e) => DailyTrendPoint.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<PeakHourPoint>> fetchPeakHours() async {
    final list = await _api.get<List<dynamic>>(ApiConstants.analyticsPeakHours, (d) => d as List<dynamic>);
    return list.map((e) => PeakHourPoint.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<AlarmBreakdownPoint>> fetchAlarmBreakdown() async {
    final list = await _api.get<List<dynamic>>(ApiConstants.analyticsAlarmBreakdown, (d) => d as List<dynamic>);
    return list.map((e) => AlarmBreakdownPoint.fromJson(e as Map<String, dynamic>)).toList();
  }
}
