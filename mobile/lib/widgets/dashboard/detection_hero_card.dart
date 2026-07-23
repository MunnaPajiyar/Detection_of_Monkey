import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../models/detection_model.dart';
import '../../themes/app_colors.dart';
import '../common/detection_image_view.dart';
import '../common/status_badge.dart';

/// The main "Latest Monkey Image" hero card on the dashboard. Wrapped in a
/// [Hero] keyed by the detection id so tapping it into the detail screen
/// animates smoothly, and so Flutter never conflates two different
/// detections' images into the same Hero tag.
class DetectionHeroCard extends StatelessWidget {
  final DetectionModel? detection;
  final VoidCallback? onTap;

  const DetectionHeroCard({super.key, this.detection, this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final d = detection;

    if (d == null) {
      return Card(
        child: Container(
          height: 220,
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.pets_outlined, size: 48, color: Theme.of(context).colorScheme.outline),
              const SizedBox(height: 12),
              Text(l10n.noDetectionsYet, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: 'detection_image_${d.id}',
              child: SizedBox(
                height: 220,
                width: double.infinity,
                child: DetectionImageView(detection: d, height: 220, borderRadius: BorderRadius.zero),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.latestDetection, style: Theme.of(context).textTheme.titleMedium),
                      StatusBadge(
                        label: '${d.confidencePercent}%',
                        color: d.confidence >= 0.8 ? AppColors.alertRed : AppColors.accentAmber,
                        icon: Icons.visibility_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.access_time_rounded, size: 16, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(
                        '${DateFormat.yMMMd().format(d.detectionDate)} • ${d.detectionTime}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                      ),
                    ],
                  ),
                  if (d.farmName != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.agriculture_rounded, size: 16, color: Colors.grey),
                        const SizedBox(width: 6),
                        Text(d.farmName!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
