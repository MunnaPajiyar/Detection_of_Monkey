import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../providers/analytics_provider.dart';
import '../../repositories/reports_repository.dart';
import '../../themes/app_colors.dart';
import '../../widgets/charts/alarm_pie_chart.dart';
import '../../widgets/charts/peak_hours_bar_chart.dart';
import '../../widgets/charts/trend_line_chart.dart';
import '../../widgets/common/skeleton_loader.dart';
import '../../widgets/dashboard/stat_card.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  bool _loaded = false;
  bool _exporting = false;
  final _reportsRepo = ReportsRepository();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AnalyticsProvider>().loadAll());
  }

  Future<void> _export(ReportFormat format) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _exporting = true);
    try {
      final path = await _reportsRepo.downloadReport(format);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${l10n.reportExported}\n$path')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final analytics = context.watch<AnalyticsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.analytics),
        actions: [
          PopupMenuButton<ReportFormat>(
            enabled: !_exporting,
            icon: _exporting
                ? const Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)))
                : const Icon(Icons.ios_share_rounded),
            onSelected: _export,
            itemBuilder: (context) => [
              PopupMenuItem(value: ReportFormat.pdf, child: Text(l10n.exportPdf)),
              PopupMenuItem(value: ReportFormat.csv, child: Text(l10n.exportCsv)),
              PopupMenuItem(value: ReportFormat.excel, child: Text(l10n.exportExcel)),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<AnalyticsProvider>().loadAll(),
        child: analytics.isLoading && analytics.trends.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(16),
                children: const [SkeletonCard(), SizedBox(height: 12), SkeletonCard()],
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.5,
                    children: [
                      StatCard(label: l10n.todaysDetections, value: '${analytics.summary.todayCount}', icon: Icons.today_rounded, color: AppColors.primaryGreen),
                      StatCard(label: l10n.weeklyDetections, value: '${analytics.summary.weeklyCount}', icon: Icons.calendar_view_week_rounded, color: AppColors.infoBlue),
                      StatCard(label: l10n.monthlyDetections, value: '${analytics.summary.monthlyCount}', icon: Icons.calendar_month_rounded, color: AppColors.accentAmber),
                      StatCard(
                        label: l10n.averageConfidence,
                        value: '${(analytics.summary.averageConfidence * 100).round()}%',
                        icon: Icons.insights_rounded,
                        color: AppColors.alertRed,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(l10n.detectionTrends, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Card(child: Padding(padding: const EdgeInsets.all(16), child: TrendLineChart(points: analytics.trends))),
                  const SizedBox(height: 24),
                  Text(l10n.peakDetectionHours, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Card(child: Padding(padding: const EdgeInsets.all(16), child: PeakHoursBarChart(points: analytics.peakHours))),
                  const SizedBox(height: 24),
                  Text(l10n.alarmBreakdown, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Card(child: Padding(padding: const EdgeInsets.all(16), child: AlarmPieChart(points: analytics.alarmBreakdown))),
                  const SizedBox(height: 24),
                ],
              ),
      ),
    );
  }
}
