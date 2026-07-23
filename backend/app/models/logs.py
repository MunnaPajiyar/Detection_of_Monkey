from app.extensions import db
from app.models.base import TimestampMixin


class SMSLog(db.Model, TimestampMixin):
    __tablename__ = "sms_logs"

    id = db.Column(db.Integer, primary_key=True)
    detection_id = db.Column(db.Integer, db.ForeignKey("detections.id"), nullable=True)
    farmer_id = db.Column(db.Integer, db.ForeignKey("farmers.id"), nullable=True)

    phone_number = db.Column(db.String(20), nullable=False)
    message = db.Column(db.String(500), nullable=False)
    provider = db.Column(db.String(30), default="sparrow")
    status = db.Column(db.String(20), default="pending")  # pending | sent | failed
    provider_response = db.Column(db.Text, nullable=True)
    sent_at = db.Column(db.DateTime(timezone=True), nullable=True)

    def to_dict(self):
        return {
            "id": self.id,
            "phone_number": self.phone_number,
            "message": self.message,
            "provider": self.provider,
            "status": self.status,
            "sent_at": self.sent_at.isoformat() if self.sent_at else None,
        }


class TelegramLog(db.Model, TimestampMixin):
    __tablename__ = "telegram_logs"

    id = db.Column(db.Integer, primary_key=True)
    detection_id = db.Column(db.Integer, db.ForeignKey("detections.id"), nullable=True)
    farmer_id = db.Column(db.Integer, db.ForeignKey("farmers.id"), nullable=True)

    chat_id = db.Column(db.String(50), nullable=False)
    message = db.Column(db.String(1000), nullable=False)
    status = db.Column(db.String(20), default="pending")
    provider_response = db.Column(db.Text, nullable=True)
    sent_at = db.Column(db.DateTime(timezone=True), nullable=True)

    def to_dict(self):
        return {
            "id": self.id,
            "chat_id": self.chat_id,
            "status": self.status,
            "sent_at": self.sent_at.isoformat() if self.sent_at else None,
        }


class AlarmLog(db.Model, TimestampMixin):
    __tablename__ = "alarm_logs"

    id = db.Column(db.Integer, primary_key=True)
    detection_id = db.Column(db.Integer, db.ForeignKey("detections.id"), nullable=True)
    device_id = db.Column(db.Integer, db.ForeignKey("devices.id"), nullable=True)

    source = db.Column(db.String(30), nullable=False)  # raspberry_pi_speaker | bluetooth_speaker | mobile_alarm | both
    status = db.Column(db.String(20), default="active")  # active | stopped
    started_at = db.Column(db.DateTime(timezone=True), nullable=False)
    stopped_at = db.Column(db.DateTime(timezone=True), nullable=True)
    duration_sec = db.Column(db.Integer, default=0)

    def to_dict(self):
        return {
            "id": self.id,
            "source": self.source,
            "status": self.status,
            "started_at": self.started_at.isoformat(),
            "stopped_at": self.stopped_at.isoformat() if self.stopped_at else None,
            "duration_sec": self.duration_sec,
        }


class AuditLog(db.Model, TimestampMixin):
    __tablename__ = "audit_logs"

    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(db.Integer, db.ForeignKey("users.id"), nullable=True)
    action = db.Column(db.String(100), nullable=False)
    entity_type = db.Column(db.String(50))
    entity_id = db.Column(db.String(50))
    details = db.Column(db.JSON, nullable=True)
    ip_address = db.Column(db.String(45))

    def to_dict(self):
        return {
            "id": self.id,
            "user_id": self.user_id,
            "action": self.action,
            "entity_type": self.entity_type,
            "entity_id": self.entity_id,
            "details": self.details,
            "ip_address": self.ip_address,
            "created_at": self.created_at.isoformat(),
        }
