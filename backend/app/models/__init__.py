"""Import every model so Flask-Migrate / SQLAlchemy metadata discovers them."""
from app.models.role import Role  # noqa: F401
from app.models.user import User  # noqa: F401
from app.models.farmer import Farmer, FarmerPhone, TelegramSubscriber  # noqa: F401
from app.models.device import Device  # noqa: F401
from app.models.detection import Detection, DetectionImage, DetectionHistory  # noqa: F401
from app.models.notification import Notification, DeviceToken  # noqa: F401
from app.models.logs import SMSLog, TelegramLog, AlarmLog, AuditLog  # noqa: F401
from app.models.analytics import AnalyticsDaily  # noqa: F401
from app.models.settings import Setting  # noqa: F401
from app.models.backup import Backup  # noqa: F401

__all__ = [
    "Role", "User", "Farmer", "FarmerPhone", "TelegramSubscriber", "Device",
    "Detection", "DetectionImage", "DetectionHistory", "Notification", "DeviceToken",
    "SMSLog", "TelegramLog", "AlarmLog", "AuditLog", "AnalyticsDaily", "Setting", "Backup",
]
