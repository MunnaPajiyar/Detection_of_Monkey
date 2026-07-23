import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../models/detection_model.dart';

/// Renders a detection's photo, always keyed by the detection id so Flutter
/// never reuses a stale image widget/cache entry for a different detection —
/// the client-side half of the cache-busting fix.
///
/// Prefers the locally-downloaded file (works offline); falls back to
/// [CachedNetworkImage] using the server's already-versioned `?v=` URL as the
/// cache key when no local copy exists yet.
class DetectionImageView extends StatelessWidget {
  final DetectionModel detection;
  final double? height;
  final double? width;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const DetectionImageView({
    super.key,
    required this.detection,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(16);

    Widget image;
    if (detection.localImagePath != null && File(detection.localImagePath!).existsSync()) {
      image = Image.file(
        File(detection.localImagePath!),
        key: ValueKey('local_${detection.id}'),
        height: height,
        width: width,
        fit: fit,
        errorBuilder: (_, __, ___) => _placeholder(context),
      );
    } else if (detection.imageUrl != null) {
      image = CachedNetworkImage(
        key: ValueKey('remote_${detection.id}'),
        imageUrl: detection.imageUrl!,
        cacheKey: detection.imageUrl,
        height: height,
        width: width,
        fit: fit,
        placeholder: (_, __) => _loading(context),
        errorWidget: (_, __, ___) => _placeholder(context),
      );
    } else {
      image = _placeholder(context);
    }

    return ClipRRect(borderRadius: radius, child: image);
  }

  Widget _loading(BuildContext context) => Container(
        height: height,
        width: width,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );

  Widget _placeholder(BuildContext context) => Container(
        height: height,
        width: width,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Icon(Icons.image_not_supported_outlined, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 40),
      );
}
