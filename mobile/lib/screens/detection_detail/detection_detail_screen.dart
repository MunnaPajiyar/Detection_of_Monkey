import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../models/detection_model.dart';
import '../../providers/detection_provider.dart';
import '../../themes/app_colors.dart';
import '../../widgets/common/detection_image_view.dart';
import '../../widgets/common/status_badge.dart';

class DetectionDetailScreen extends StatelessWidget {
  final DetectionModel detection;

  const DetectionDetailScreen({super.key, required this.detection});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.latestDetection),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _confirmDelete(context, l10n),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: 'detection_image_${detection.id}',
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: DetectionImageView(detection: detection, borderRadius: BorderRadius.circular(20)),
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                StatusBadge(label: '${detection.confidencePercent}% ${l10n.detectionConfidence}', color: AppColors.alertRed, icon: Icons.percent_rounded),
                StatusBadge(label: detection.alarmStatus, color: AppColors.accentAmber, icon: Icons.campaign_rounded),
                StatusBadge(label: 'SMS: ${detection.smsStatus}', color: AppColors.infoBlue, icon: Icons.sms_outlined),
                StatusBadge(label: 'Telegram: ${detection.telegramStatus}', color: AppColors.infoBlue, icon: Icons.telegram),
              ],
            ),
            const SizedBox(height: 20),
            _detailRow(context, Icons.calendar_today_rounded, 'Date', DateFormat.yMMMMd().format(detection.detectionDate)),
            _detailRow(context, Icons.access_time_rounded, l10n.detectionTime, detection.detectionTime),
            _detailRow(context, Icons.timer_outlined, 'Duration', '${detection.detectionDurationSec}s'),
            _detailRow(context, Icons.agriculture_rounded, l10n.farmName, detection.farmName ?? '-'),
            _detailRow(context, Icons.developer_board_rounded, 'Device', detection.deviceName ?? '-'),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(BuildContext context, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 12),
          Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey)),
          const Spacer(),
          Text(value, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.delete),
        content: Text(l10n.confirmDelete),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(l10n.cancel)),
          TextButton(
            onPressed: () async {
              await dialogContext.read<DetectionProvider>().deleteDetection(detection.id);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(l10n.delete, style: const TextStyle(color: AppColors.alertRed)),
          ),
        ],
      ),
    );
  }
}
