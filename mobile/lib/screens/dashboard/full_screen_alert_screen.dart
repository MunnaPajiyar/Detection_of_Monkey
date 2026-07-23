import 'package:flutter/material.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../models/detection_model.dart';
import '../../themes/app_colors.dart';
import '../../widgets/common/detection_image_view.dart';

/// Full-screen intrusive alert shown the instant a genuinely new detection
/// arrives (required by "LIVE DETECTION -> Show full screen alert").
class FullScreenAlertScreen extends StatelessWidget {
  final DetectionModel detection;

  const FullScreenAlertScreen({super.key, required this.detection});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: AppColors.alertRedDark,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 12),
                const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 56),
                const SizedBox(height: 12),
                Text(
                  l10n.monkeyDetected,
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: DetectionImageView(detection: detection, fit: BoxFit.cover, width: double.infinity),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _InfoChip(label: l10n.detectionConfidence, value: '${detection.confidencePercent}%'),
                    _InfoChip(label: l10n.detectionTime, value: detection.detectionTime),
                    if (detection.farmName != null) _InfoChip(label: '', value: detection.farmName!),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.alertRedDark),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.ok),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String value;
  const _InfoChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        if (label.isNotEmpty) Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}
