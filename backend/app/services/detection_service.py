"""Orchestrates everything that must happen when a Raspberry Pi reports a detection:
persist it, log an immutable history entry, roll up daily analytics, and fan out
SMS / Telegram / push notifications + optional cloud image backup.
"""
from datetime import datetime, timezone

from app.extensions import db
from app.models.detection import Detection, DetectionImage, DetectionHistory
from app.models.analytics import AnalyticsDaily
from app.services.image_service import save_detection_image
from app.services.sms_service import sms_service
from app.services.telegram_service import telegram_service
from app.services.notification_service import notification_service
from app.services.backup_service import backup_service


def create_detection(device, image_file, confidence: float, object_name: str = "monkey",
                      latitude: float = None, longitude: float = None) -> Detection:
    now = datetime.now(timezone.utc)

    detection = Detection(
        device_id=device.id,
        farmer_id=device.farmer_id,
        object_name=object_name,
        confidence=confidence,
        detection_date=now.date(),
        detection_time=now.time(),
        started_at=now,
        alarm_status="active",
        latitude=latitude,
        longitude=longitude,
    )
    db.session.add(detection)
    db.session.flush()

    saved = save_detection_image(image_file, device.device_uid)
    image = DetectionImage(detection_id=detection.id, is_primary=True, **saved)
    db.session.add(image)
    db.session.flush()

    db.session.add(DetectionHistory(
        detection_public_id=detection.public_id, device_id=device.id, farmer_id=device.farmer_id,
        object_name=object_name, confidence=confidence, image_filename=image.filename,
        detection_date=detection.detection_date, detection_time=detection.detection_time,
        alarm_status=detection.alarm_status,
    ))

    _rollup_analytics(detection)

    sms_service.send_detection_alert(detection)
    telegram_service.send_detection_alert(detection)
    notification_service.notify_detection(detection)
    backup_service.backup_detection_image(image)
    if image.cloud_image_url:
        detection.cloud_backup_status = "sent"
    elif not backup_service.is_enabled():
        detection.cloud_backup_status = "disabled"
    else:
        detection.cloud_backup_status = "failed"

    db.session.commit()
    return detection


def close_detection(detection: Detection) -> Detection:
    """Called when the Pi reports the monkey has disappeared for the configured
    timeout and the alarm has stopped — finalizes duration + alarm_status."""
    now = datetime.now(timezone.utc)
    detection.ended_at = now
    detection.detection_duration_sec = max(0, int((now - detection.started_at).total_seconds()))
    detection.alarm_status = "stopped"

    history = DetectionHistory.query.filter_by(detection_public_id=detection.public_id).first()
    if history:
        history.detection_duration_sec = detection.detection_duration_sec
        history.alarm_status = detection.alarm_status

    db.session.commit()
    return detection


def _rollup_analytics(detection: Detection) -> None:
    row = AnalyticsDaily.query.filter_by(
        farmer_id=detection.farmer_id, device_id=detection.device_id, date=detection.detection_date
    ).first()
    hour = detection.detection_time.hour
    if row is None:
        row = AnalyticsDaily(
            farmer_id=detection.farmer_id, device_id=detection.device_id, date=detection.detection_date,
            total_detections=0, avg_confidence=0.0, max_confidence=0.0, peak_hour=hour,
        )
        db.session.add(row)

    prev_total = row.total_detections
    row.avg_confidence = ((row.avg_confidence * prev_total) + detection.confidence) / (prev_total + 1)
    row.max_confidence = max(row.max_confidence, detection.confidence)
    row.total_detections = prev_total + 1
    # naive but effective peak-hour tracking: whichever hour has accumulated the
    # most detections today becomes peak_hour, recomputed from history each time.
    from sqlalchemy import func
    hour_counts = (
        db.session.query(func.extract("hour", DetectionHistory.detection_time), func.count())
        .filter(DetectionHistory.farmer_id == detection.farmer_id, DetectionHistory.detection_date == detection.detection_date)
        .group_by(func.extract("hour", DetectionHistory.detection_time))
        .all()
    )
    if hour_counts:
        row.peak_hour = int(max(hour_counts, key=lambda x: x[1])[0])
