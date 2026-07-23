from app.extensions import db
from app.models.base import TimestampMixin


class AnalyticsDaily(db.Model, TimestampMixin):
    """Pre-aggregated per-day, per-farm rollup for fast analytics/report queries."""

    __tablename__ = "analytics_daily"

    id = db.Column(db.Integer, primary_key=True)
    farmer_id = db.Column(db.Integer, db.ForeignKey("farmers.id"), nullable=False, index=True)
    device_id = db.Column(db.Integer, db.ForeignKey("devices.id"), nullable=True)
    date = db.Column(db.Date, nullable=False, index=True)

    total_detections = db.Column(db.Integer, default=0)
    avg_confidence = db.Column(db.Float, default=0.0)
    max_confidence = db.Column(db.Float, default=0.0)
    peak_hour = db.Column(db.Integer, nullable=True)  # 0-23
    total_alarm_sec = db.Column(db.Integer, default=0)

    __table_args__ = (db.UniqueConstraint("farmer_id", "device_id", "date", name="uq_farmer_device_date"),)

    def to_dict(self):
        return {
            "date": self.date.isoformat(),
            "total_detections": self.total_detections,
            "avg_confidence": round(self.avg_confidence or 0, 4),
            "max_confidence": round(self.max_confidence or 0, 4),
            "peak_hour": self.peak_hour,
            "total_alarm_sec": self.total_alarm_sec,
        }
