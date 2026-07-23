from app.extensions import db
from app.models.base import TimestampMixin

NOTIF_PUSH = "push"
NOTIF_SMS = "sms"
NOTIF_TELEGRAM = "telegram"
NOTIF_TYPES = (NOTIF_PUSH, NOTIF_SMS, NOTIF_TELEGRAM)


class Notification(db.Model, TimestampMixin):
    __tablename__ = "notifications"

    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(db.Integer, db.ForeignKey("users.id"), nullable=True, index=True)
    detection_id = db.Column(db.Integer, db.ForeignKey("detections.id"), nullable=True)

    type = db.Column(db.String(20), default=NOTIF_PUSH, nullable=False)
    title = db.Column(db.String(150), nullable=False)
    message = db.Column(db.String(500), nullable=False)
    image_url = db.Column(db.String(500), nullable=True)

    is_read = db.Column(db.Boolean, default=False)
    sent_at = db.Column(db.DateTime(timezone=True), nullable=True)

    def to_dict(self):
        return {
            "id": self.id,
            "type": self.type,
            "title": self.title,
            "message": self.message,
            "image_url": self.image_url,
            "is_read": self.is_read,
            "sent_at": self.sent_at.isoformat() if self.sent_at else None,
            "created_at": self.created_at.isoformat(),
        }


class DeviceToken(db.Model, TimestampMixin):
    """FCM push-notification token registered by a Flutter device."""

    __tablename__ = "device_tokens"

    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(db.Integer, db.ForeignKey("users.id"), nullable=False)
    fcm_token = db.Column(db.String(255), nullable=False)
    platform = db.Column(db.String(20), default="android")
    is_active = db.Column(db.Boolean, default=True)

    __table_args__ = (db.UniqueConstraint("user_id", "fcm_token", name="uq_user_token"),)
