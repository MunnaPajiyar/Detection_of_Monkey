from app.extensions import db
from app.models.base import TimestampMixin, gen_uid

FARMER_PENDING = "pending"
FARMER_APPROVED = "approved"
FARMER_REJECTED = "rejected"


class Farmer(db.Model, TimestampMixin):
    __tablename__ = "farmers"

    id = db.Column(db.Integer, primary_key=True)
    public_id = db.Column(db.String(20), unique=True, default=lambda: gen_uid("frm_"))
    user_id = db.Column(db.Integer, db.ForeignKey("users.id"), unique=True, nullable=False)

    farm_name = db.Column(db.String(150), nullable=False)
    address = db.Column(db.String(255))
    province = db.Column(db.String(80))
    district = db.Column(db.String(80))
    municipality = db.Column(db.String(80))
    ward = db.Column(db.String(10))

    status = db.Column(db.String(20), default=FARMER_PENDING, nullable=False, index=True)
    approved_by = db.Column(db.Integer, db.ForeignKey("users.id"), nullable=True)
    approved_at = db.Column(db.DateTime(timezone=True), nullable=True)
    rejection_reason = db.Column(db.String(255), nullable=True)

    user = db.relationship("User", back_populates="farmer_profile", foreign_keys=[user_id])
    devices = db.relationship("Device", back_populates="farmer", lazy="dynamic")
    phone_numbers = db.relationship(
        "FarmerPhone", back_populates="farmer", cascade="all, delete-orphan", lazy="dynamic"
    )
    telegram_subscribers = db.relationship(
        "TelegramSubscriber", back_populates="farmer", cascade="all, delete-orphan", lazy="dynamic"
    )

    def to_dict(self):
        return {
            "id": self.id,
            "public_id": self.public_id,
            "farm_name": self.farm_name,
            "address": self.address,
            "province": self.province,
            "district": self.district,
            "municipality": self.municipality,
            "ward": self.ward,
            "status": self.status,
            "approved_at": self.approved_at.isoformat() if self.approved_at else None,
            "full_name": self.user.full_name if self.user else None,
            "phone_number": self.user.phone_number if self.user else None,
            "email": self.user.email if self.user else None,
        }


class FarmerPhone(db.Model, TimestampMixin):
    """Additional phone numbers a farmer registers to receive SMS alerts."""

    __tablename__ = "farmer_phones"

    id = db.Column(db.Integer, primary_key=True)
    farmer_id = db.Column(db.Integer, db.ForeignKey("farmers.id"), nullable=False)
    phone_number = db.Column(db.String(20), nullable=False)
    label = db.Column(db.String(50))
    is_active = db.Column(db.Boolean, default=True)

    farmer = db.relationship("Farmer", back_populates="phone_numbers")

    __table_args__ = (db.UniqueConstraint("farmer_id", "phone_number", name="uq_farmer_phone"),)

    def to_dict(self):
        return {"id": self.id, "phone_number": self.phone_number, "label": self.label, "is_active": self.is_active}


class TelegramSubscriber(db.Model, TimestampMixin):
    """Telegram users/groups (chat IDs) subscribed to a farm's detection alerts."""

    __tablename__ = "telegram_subscribers"

    id = db.Column(db.Integer, primary_key=True)
    farmer_id = db.Column(db.Integer, db.ForeignKey("farmers.id"), nullable=True)  # null = global/admin subscriber
    chat_id = db.Column(db.String(50), nullable=False)
    chat_type = db.Column(db.String(20), default="user")  # user | group
    label = db.Column(db.String(80))
    is_active = db.Column(db.Boolean, default=True)

    farmer = db.relationship("Farmer", back_populates="telegram_subscribers")

    __table_args__ = (db.UniqueConstraint("farmer_id", "chat_id", name="uq_farmer_chat"),)

    def to_dict(self):
        return {"id": self.id, "chat_id": self.chat_id, "chat_type": self.chat_type, "label": self.label}
