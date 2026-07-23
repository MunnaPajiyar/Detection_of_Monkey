"""In-app + push (FCM) notifications for detection events."""
from datetime import datetime, timezone
from flask import current_app


class NotificationService:
    def _firebase_app(self):
        cred_path = current_app.config.get("FIREBASE_CREDENTIALS_JSON")
        if not cred_path:
            return None
        try:
            import firebase_admin
            from firebase_admin import credentials
            if not firebase_admin._apps:
                firebase_admin.initialize_app(credentials.Certificate(cred_path))
            return firebase_admin.get_app()
        except Exception:
            current_app.logger.exception("Failed to initialize Firebase app")
            return None

    def _push_fcm(self, tokens: list[str], title: str, body: str, image_url: str = None, data: dict = None):
        if not tokens or self._firebase_app() is None:
            return False
        try:
            from firebase_admin import messaging
            message = messaging.MulticastMessage(
                notification=messaging.Notification(title=title, body=body, image=image_url),
                data={k: str(v) for k, v in (data or {}).items()},
                tokens=tokens,
            )
            messaging.send_multicast(message)
            return True
        except Exception:
            current_app.logger.exception("FCM push failed")
            return False

    def notify_detection(self, detection) -> None:
        from app.extensions import db
        from app.models.notification import Notification, DeviceToken

        farmer = detection.farmer
        if not farmer or not farmer.user:
            return

        image = detection.primary_image
        title = "Monkey Detected!"
        message = (
            f"{round(detection.confidence * 100)}% confidence at "
            f"{detection.detection_time.strftime('%I:%M %p')} on {farmer.farm_name}"
        )
        image_url = image.cache_busted_url(current_app.config["PUBLIC_BASE_URL"]) if image else None

        notif = Notification(
            user_id=farmer.user.id, detection_id=detection.id, type="push",
            title=title, message=message, image_url=image_url,
            sent_at=datetime.now(timezone.utc),
        )
        db.session.add(notif)

        tokens = [t.fcm_token for t in DeviceToken.query.filter_by(user_id=farmer.user.id, is_active=True).all()]
        pushed = self._push_fcm(tokens, title, message, image_url, data={"detection_id": detection.public_id})
        detection.push_status = "sent" if pushed else ("failed" if tokens else "disabled")


notification_service = NotificationService()
