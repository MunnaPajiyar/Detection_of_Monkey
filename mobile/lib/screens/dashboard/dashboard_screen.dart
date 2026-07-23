import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../models/device_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/detection_provider.dart';
import '../../providers/settings_provider.dart';
import '../../repositories/device_repository.dart';
import '../../themes/app_colors.dart';
import '../../widgets/common/offline_banner.dart';
import '../../widgets/common/skeleton_loader.dart';
import '../../widgets/common/status_badge.dart';
import '../../widgets/dashboard/detection_hero_card.dart';
import '../../widgets/dashboard/live_clock.dart';
import '../../widgets/dashboard/stat_card.dart';
import '../admin/admin_screen.dart';
import '../detection_detail/detection_detail_screen.dart';
import 'full_screen_alert_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DeviceModel? _primaryDevice;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final detectionProvider = context.read<DetectionProvider>();
    final settings = context.read<SettingsProvider>().settings;

    detectionProvider.addListener(_onDetectionChanged);
    await detectionProvider.loadInitial();
    detectionProvider.startPolling(settings);
    _loadDevice();
  }

  Future<void> _loadDevice() async {
    try {
      final devices = await DeviceRepository().listDevices();
      if (mounted && devices.isNotEmpty) {
        setState(() => _primaryDevice = devices.first);
      }
    } catch (_) {
      // Offline or unauthorized for this role — dashboard still works without device status.
    }
  }

  void _onDetectionChanged() {
    final detectionProvider = context.read<DetectionProvider>();
    final alert = detectionProvider.pendingAlert;
    if (alert != null) {
      detectionProvider.clearPendingAlert();
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => FullScreenAlertScreen(detection: alert), fullscreenDialog: true));
    }
  }

  @override
  void dispose() {
    context.read<DetectionProvider>().removeListener(_onDetectionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final detectionProvider = context.watch<DetectionProvider>();
    final auth = context.watch<AuthProvider>();
    final settings = context.watch<SettingsProvider>().settings;

    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.dashboard} • ${AppConstants.appName}'),
        actions: [
          if (auth.isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_outlined),
              tooltip: 'Admin',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdminScreen())),
            ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: l10n.refresh,
            onPressed: () => detectionProvider.refreshNow(settings),
          ),
        ],
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => detectionProvider.refreshNow(settings),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          auth.currentUser?.fullName ?? '',
                          style: Theme.of(context).textTheme.titleLarge,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const LiveClock(),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildStatusRow(context, l10n),
                  const SizedBox(height: 16),
                  if (detectionProvider.state == DashboardLoadState.loading && detectionProvider.latestDetection == null)
                    const SkeletonCard()
                  else
                    DetectionHeroCard(
                      detection: detectionProvider.latestDetection,
                      onTap: detectionProvider.latestDetection == null
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => DetectionDetailScreen(detection: detectionProvider.latestDetection!)),
                              ),
                    ),
                  const SizedBox(height: 20),
                  Text('Detection Statistics', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.5,
                    children: [
                      StatCard(
                        label: l10n.todayDetections,
                        value: '${detectionProvider.history.where((d) => _isToday(d.detectionDate)).length}',
                        icon: Icons.today_rounded,
                        color: AppColors.primaryGreen,
                      ),
                      StatCard(
                        label: l10n.weeklyDetections,
                        value: '${detectionProvider.history.where((d) => _isThisWeek(d.detectionDate)).length}',
                        icon: Icons.calendar_view_week_rounded,
                        color: AppColors.infoBlue,
                      ),
                      StatCard(
                        label: l10n.monthlyDetections,
                        value: '${detectionProvider.history.where((d) => _isThisMonth(d.detectionDate)).length}',
                        icon: Icons.calendar_month_rounded,
                        color: AppColors.accentAmber,
                      ),
                      StatCard(
                        label: l10n.lastDetection,
                        value: detectionProvider.latestDetection?.detectionTime ?? '--:--',
                        icon: Icons.history_rounded,
                        color: AppColors.alertRed,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (detectionProvider.isMobileAlarmActive)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.alertRed, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16)),
                        onPressed: () => detectionProvider.stopMobileAlarm(),
                        icon: const Icon(Icons.notifications_off_rounded),
                        label: Text(l10n.stopMobileAlarm),
                      ),
                    ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow(BuildContext context, AppLocalizations l10n) {
    final isOnline = _primaryDevice?.isOnline ?? false;
    return Row(
      children: [
        Expanded(
          child: StatusBadge(
            label: '${l10n.raspberryPiStatus}: ${isOnline ? l10n.online : l10n.offline}',
            color: isOnline ? AppColors.safeGreen : AppColors.alertRed,
            icon: Icons.developer_board_rounded,
          ),
        ),
      ],
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  bool _isThisWeek(DateTime date) {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    return date.isAfter(weekStart.subtract(const Duration(days: 1)));
  }

  bool _isThisMonth(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month;
  }
}
