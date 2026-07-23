from app.extensions import db
from app.models.base import TimestampMixin, gen_uid

STATUS_PENDING = "pending"
STATUS_SENT = "sent"
STATUS_FAILED = "failed"
STATUS_DISABLED = "disabled"
DELIVERY_STATUSES = (STATUS_PENDING, STATUS_SENT, STATUS_FAILED, STATUS_DISABLED)

ALARM_ACTIVE = "active"
ALARM_STOPPED = "stopped"
ALARM_NONE = "none"


class Detection(db.Model, TimestampMixin):
    """One monkey-detection event reported by a Raspberry Pi device."""

    __tablename__ = "detections"

    id = db.Column(db.Integer, primary_key=True)
    public_id = db.Column(db.String(24), unique=True, index=True, default=lambda: gen_uid("det_"))

    device_id = db.Column(db.Integer, db.ForeignKey("devices.id"), nullable=False, index=True)
    farmer_id = db.Column(db.Integer, db.ForeignKey("farmers.id"), nullable=False, index=True)

    object_name = db.Column(db.String(50), default="monkey", nullable=False)
    confidence = db.Column(db.Float, nullable=False)

    detection_date = db.Column(db.Date, nullable=False, index=True)
    detection_time = db.Column(db.Time, nullable=False)

    # Continuous-presence tracking: alarm starts at first sighting, stays active
    # while the monkey keeps re-appearing, and detection_duration_sec is the
    # total elapsed seconds from first sighting to the alarm being silenced.
    started_at = db.Column(db.DateTime(timezone=True), nullable=False)
    ended_at = db.Column(db.DateTime(timezone=True), nullable=True)
    detection_duration_sec = db.Column(db.Integer, default=0)

    alarm_status = db.Column(db.String(20), default=ALARM_NONE, nullable=False)
    sms_status = db.Column(db.String(20), default=STATUS_PENDING, nullable=False)
    telegram_status = db.Column(db.String(20), default=STATUS_PENDING, nullable=False)
    push_status = db.Column(db.String(20), default=STATUS_PENDING, nullable=False)
    cloud_backup_status = db.Column(db.String(20), default=STATUS_PENDING, nullable=False)

    latitude = db.Column(db.Float, nullable=True)
    longitude = db.Column(db.Float, nullable=True)

    device = db.relationship("Device", back_populates="detections")
    farmer = db.relationship("Farmer")
    images = db.relationship(
        "DetectionImage", back_populates="detection", cascade="all, delete-orphan", lazy="dynamic",
        order_by="DetectionImage.created_at.desc()",
    )

    @property
    def primary_image(self):
        return self.images.filter_by(is_primary=True).first() or self.images.first()

    def to_dict(self, base_url: str = ""):
        img = self.primary_image
        return {
            "id": self.public_id,
            "device_id": self.device.device_uid if self.device else None,
            "device_name": self.device.name if self.device else None,
            "farmer_id": self.farmer.public_id if self.farmer else None,
            "farm_name": self.farmer.farm_name if self.farmer else None,
            "object_name": self.object_name,
            "confidence": round(self.confidence, 4),
            "detection_date": self.detection_date.isoformat(),
            "detection_time": self.detection_time.strftime("%H:%M:%S"),
            "started_at": self.started_at.isoformat(),
            "ended_at": self.ended_at.isoformat() if self.ended_at else None,
            "detection_duration_sec": self.detection_duration_sec,
            "alarm_status": self.alarm_status,
            "sms_status": self.sms_status,
            "telegram_status": self.telegram_status,
            "push_status": self.push_status,
            "cloud_backup_status": self.cloud_backup_status,
            "latitude": self.latitude,
            "longitude": self.longitude,
            # image_url carries a version query param (?v=<updated_at ts>) so Flutter's
            # CachedNetworkImage never serves a stale image for a re-used filename.
            "image_url": img.cache_busted_url(base_url) if img else None,
            "image_filename": img.filename if img else None,
            "created_at": self.created_at.isoformat(),
            "updated_at": self.updated_at.isoformat(),
        }


class DetectionImage(db.Model, TimestampMixin):
    """Physical image file(s) captured for a detection event."""

    __tablename__ = "detection_images"

    id = db.Column(db.Integer, primary_key=True)
    detection_id = db.Column(db.Integer, db.ForeignKey("detections.id"), nullable=False, index=True)

    filename = db.Column(db.String(255), nullable=False, unique=True)
    local_path = db.Column(db.String(500), nullable=False)
    cloud_image_url = db.Column(db.String(500), nullable=True)
    is_primary = db.Column(db.Boolean, default=True)
    file_size_bytes = db.Column(db.Integer)
    width = db.Column(db.Integer)
    height = db.Column(db.Integer)

    detection = db.relationship("Detection", back_populates="images")

    def cache_busted_url(self, base_url: str) -> str:
        version = int(self.updated_at.timestamp())
        return f"{base_url.rstrip('/')}/api/v1/detections/images/{self.filename}?v={version}"

    def to_dict(self):
        return {
            "id": self.id,
            "filename": self.filename,
            "cloud_image_url": self.cloud_image_url,
            "is_primary": self.is_primary,
        }


class DetectionHistory(db.Model, TimestampMixin):
    """Append-only, immutable log entry created on every detection event.

    Kept separate from `Detection` so that deleting/editing a live detection
    record never erases historical/report data — matches the required
    'Detection History' table in the schema.
    """

    __tablename__ = "detection_history"

    id = db.Column(db.Integer, primary_key=True)
    detection_public_id = db.Column(db.String(24), nullable=False, index=True, unique=True)
    device_id = db.Column(db.Integer, db.ForeignKey("devices.id"), nullable=False)
    farmer_id = db.Column(db.Integer, db.ForeignKey("farmers.id"), nullable=False)

    object_name = db.Column(db.String(50))
    confidence = db.Column(db.Float)
    image_filename = db.Column(db.String(255))
    detection_date = db.Column(db.Date, nullable=False, index=True)
    detection_time = db.Column(db.Time, nullable=False)
    detection_duration_sec = db.Column(db.Integer, default=0)
    alarm_status = db.Column(db.String(20))

    def to_dict(self):
        return {
            "detection_id": self.detection_public_id,
            "device_id": self.device_id,
            "farmer_id": self.farmer_id,
            "object_name": self.object_name,
            "confidence": self.confidence,
            "image_filename": self.image_filename,
            "detection_date": self.detection_date.isoformat(),
            "detection_time": self.detection_time.strftime("%H:%M:%S"),
            "detection_duration_sec": self.detection_duration_sec,
            "alarm_status": self.alarm_status,
        }
