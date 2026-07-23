from app.extensions import db
from app.models.base import TimestampMixin, gen_uid

ALARM_SOURCE_PI = "raspberry_pi_speaker"
ALARM_SOURCE_BLUETOOTH = "bluetooth_speaker"
ALARM_SOURCE_MOBILE = "mobile_alarm"
ALARM_SOURCE_BOTH = "both"
ALARM_SOURCES = (ALARM_SOURCE_PI, ALARM_SOURCE_BLUETOOTH, ALARM_SOURCE_MOBILE, ALARM_SOURCE_BOTH)


class Device(db.Model, TimestampMixin):
    """A registered Raspberry Pi unit deployed at a farmer's field."""

    __tablename__ = "devices"

    id = db.Column(db.Integer, primary_key=True)
    device_uid = db.Column(db.String(40), unique=True, nullable=False, default=lambda: gen_uid("rpi_"))
    api_key = db.Column(db.String(64), unique=True, nullable=False, default=lambda: gen_uid("key_"))

    name = db.Column(db.String(100), nullable=False)
    farmer_id = db.Column(db.Integer, db.ForeignKey("farmers.id"), nullable=False)

    ip_address = db.Column(db.String(45))
    firmware_version = db.Column(db.String(30))

    is_online = db.Column(db.Boolean, default=False, nullable=False)
    last_seen_at = db.Column(db.DateTime(timezone=True))

    confidence_threshold = db.Column(db.Float, default=0.80, nullable=False)
    alarm_disappear_timeout_sec = db.Column(db.Integer, default=3, nullable=False)
    alarm_source = db.Column(db.String(30), default=ALARM_SOURCE_PI, nullable=False)
    alarm_volume = db.Column(db.Integer, default=80)  # 0-100

    latitude = db.Column(db.Float, nullable=True)
    longitude = db.Column(db.Float, nullable=True)

    is_active = db.Column(db.Boolean, default=True)

    farmer = db.relationship("Farmer", back_populates="devices")
    detections = db.relationship("Detection", back_populates="device", lazy="dynamic")

    def to_dict(self):
        return {
            "id": self.id,
            "device_uid": self.device_uid,
            "name": self.name,
            "farmer_id": self.farmer_id,
            "farm_name": self.farmer.farm_name if self.farmer else None,
            "ip_address": self.ip_address,
            "firmware_version": self.firmware_version,
            "is_online": self.is_online,
            "last_seen_at": self.last_seen_at.isoformat() if self.last_seen_at else None,
            "confidence_threshold": self.confidence_threshold,
            "alarm_disappear_timeout_sec": self.alarm_disappear_timeout_sec,
            "alarm_source": self.alarm_source,
            "alarm_volume": self.alarm_volume,
            "latitude": self.latitude,
            "longitude": self.longitude,
            "is_active": self.is_active,
        }
