import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../models/analytics_model.dart';
import '../../themes/app_colors.dart';

class AlarmPieChart extends StatelessWidget {
  final List<AlarmBreakdownPoint> points;

  const AlarmPieChart({super.key, required this.points});

  Color _colorFor(String status) {
    switch (status) {
      case 'active':
        return AppColors.alertRed;
      case 'stopped':
        return AppColors.safeGreen;
      default:
        return AppColors.infoBlue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = points.fold<int>(0, (sum, p) => sum + p.count);
    if (points.isEmpty || total == 0) {
      return const SizedBox(height: 200, child: Center(child: Text('No data yet')));
    }

    return SizedBox(
      height: 220,
      child: Row(
        children: [
          Expanded(
            child: PieChart(
              PieChartData(
                sectionsSpace: 3,
                centerSpaceRadius: 40,
                sections: [
                  for (final p in points)
                    PieChartSectionData(
                      value: p.count.toDouble(),
                      title: '${((p.count / total) * 100).round()}%',
                      color: _colorFor(p.status),
                      radius: 60,
                      titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final p in points)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(width: 10, height: 10, decoration: BoxDecoration(color: _colorFor(p.status), shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Text('${p.status} (${p.count})', style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
