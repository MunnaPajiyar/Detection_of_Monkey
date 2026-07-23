from app.extensions import db
from app.models.base import TimestampMixin


class Setting(db.Model, TimestampMixin):
    """Global key-value application settings (SMS/Telegram/backup toggles, etc.).

    farmer_id NULL => global/system setting managed by Admin/Super Admin.
    """

    __tablename__ = "settings"

    id = db.Column(db.Integer, primary_key=True)
    farmer_id = db.Column(db.Integer, db.ForeignKey("farmers.id"), nullable=True)
    key = db.Column(db.String(100), nullable=False)
    value = db.Column(db.Text, nullable=True)

    __table_args__ = (db.UniqueConstraint("farmer_id", "key", name="uq_farmer_setting_key"),)

    def to_dict(self):
        return {"key": self.key, "value": self.value}


DEFAULT_GLOBAL_SETTINGS = {
    "sms_enabled": "false",
    "telegram_enabled": "false",
    "cloud_backup_enabled": "false",
    "cloud_backup_provider": "s3",
    "default_confidence_threshold": "0.80",
    "default_alarm_timeout_sec": "3",
    "default_alarm_source": "raspberry_pi_speaker",
    "supported_languages": "en,ne,mai",
}
