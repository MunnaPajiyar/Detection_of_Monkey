class AnalyticsSummary {
  final int todayCount;
  final int weeklyCount;
  final int monthlyCount;
  final int yearlyCount;
  final double averageConfidence;
  final double maxConfidence;
  final Map<String, dynamic>? lastDetection;

  AnalyticsSummary({
    required this.todayCount,
    required this.weeklyCount,
    required this.monthlyCount,
    required this.yearlyCount,
    required this.averageConfidence,
    required this.maxConfidence,
    this.lastDetection,
  });

  factory AnalyticsSummary.fromJson(Map<String, dynamic> json) {
    return AnalyticsSummary(
      todayCount: json['today_count'] as int? ?? 0,
      weeklyCount: json['weekly_count'] as int? ?? 0,
      monthlyCount: json['monthly_count'] as int? ?? 0,
      yearlyCount: json['yearly_count'] as int? ?? 0,
      averageConfidence: (json['average_confidence'] as num?)?.toDouble() ?? 0,
      maxConfidence: (json['max_confidence'] as num?)?.toDouble() ?? 0,
      lastDetection: json['last_detection'] as Map<String, dynamic>?,
    );
  }

  factory AnalyticsSummary.empty() => AnalyticsSummary(
        todayCount: 0,
        weeklyCount: 0,
        monthlyCount: 0,
        yearlyCount: 0,
        averageConfidence: 0,
        maxConfidence: 0,
      );
}

class DailyTrendPoint {
  final DateTime date;
  final int totalDetections;
  final double avgConfidence;

  DailyTrendPoint({required this.date, required this.totalDetections, required this.avgConfidence});

  factory DailyTrendPoint.fromJson(Map<String, dynamic> json) {
    return DailyTrendPoint(
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      totalDetections: json['total_detections'] as int? ?? 0,
      avgConfidence: (json['avg_confidence'] as num?)?.toDouble() ?? 0,
    );
  }
}

class PeakHourPoint {
  final int hour;
  final int count;

  PeakHourPoint({required this.hour, required this.count});

  factory PeakHourPoint.fromJson(Map<String, dynamic> json) {
    return PeakHourPoint(hour: json['hour'] as int? ?? 0, count: json['count'] as int? ?? 0);
  }
}

class AlarmBreakdownPoint {
  final String status;
  final int count;

  AlarmBreakdownPoint({required this.status, required this.count});

  factory AlarmBreakdownPoint.fromJson(Map<String, dynamic> json) {
    return AlarmBreakdownPoint(status: json['status'] as String? ?? 'none', count: json['count'] as int? ?? 0);
  }
}
