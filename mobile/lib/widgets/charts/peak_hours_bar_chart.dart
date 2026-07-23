import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../models/analytics_model.dart';
import '../../themes/app_colors.dart';

class PeakHoursBarChart extends StatelessWidget {
  final List<PeakHourPoint> points;

  const PeakHoursBarChart({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox(height: 200, child: Center(child: Text('No data yet')));
    }
    final byHour = {for (final p in points) p.hour: p.count};
    final maxY = points.map((p) => p.count).fold<int>(0, (a, b) => a > b ? a : b).toDouble();

    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          maxY: maxY < 5 ? 5 : maxY + 2,
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 4,
                getTitlesWidget: (value, meta) => Text('${value.toInt()}h', style: const TextStyle(fontSize: 10)),
              ),
            ),
          ),
          barGroups: [
            for (int hour = 0; hour < 24; hour++)
              BarChartGroupData(
                x: hour,
                barRods: [
                  BarChartRodData(
                    toY: (byHour[hour] ?? 0).toDouble(),
                    color: AppColors.accentAmber,
                    width: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
