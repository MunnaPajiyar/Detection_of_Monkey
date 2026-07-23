import bcrypt
from app.extensions import db
from app.models.base import TimestampMixin, gen_uid

ACCOUNT_ACTIVE = "active"
ACCOUNT_PENDING = "pending"
ACCOUNT_REJECTED = "rejected"
ACCOUNT_DISABLED = "disabled"


class User(db.Model, TimestampMixin):
    """Base account for Super Admin, Admin and Farmer roles.

    Farmer-specific profile data lives in the related Farmer row (one-to-one).
    """

    __tablename__ = "users"

    id = db.Column(db.Integer, primary_key=True)
    public_id = db.Column(db.String(20), unique=True, default=lambda: gen_uid("usr_"))
    role_id = db.Column(db.Integer, db.ForeignKey("roles.id"), nullable=False)

    full_name = db.Column(db.String(120), nullable=False)
    username = db.Column(db.String(60), unique=True, nullable=False, index=True)
    email = db.Column(db.String(120), unique=True, nullable=True)
    phone_number = db.Column(db.String(20), unique=True, nullable=True)
    password_hash = db.Column(db.String(255), nullable=False)

    status = db.Column(db.String(20), default=ACCOUNT_ACTIVE, nullable=False)
    is_email_verified = db.Column(db.Boolean, default=False)
    last_login_at = db.Column(db.DateTime(timezone=True))
    preferred_language = db.Column(db.String(10), default="en")

    role = db.relationship("Role", back_populates="users")
    farmer_profile = db.relationship(
        "Farmer", back_populates="user", uselist=False, cascade="all, delete-orphan",
        foreign_keys="Farmer.user_id",
    )

    def set_password(self, raw_password: str):
        self.password_hash = bcrypt.hashpw(raw_password.encode("utf-8"), bcrypt.gensalt()).decode("utf-8")

    def check_password(self, raw_password: str) -> bool:
        try:
            return bcrypt.checkpw(raw_password.encode("utf-8"), self.password_hash.encode("utf-8"))
        except ValueError:
            return False

    @property
    def role_name(self):
        return self.role.name if self.role else None

    def to_dict(self, include_farmer=False):
        data = {
            "id": self.id,
            "public_id": self.public_id,
            "full_name": self.full_name,
            "username": self.username,
            "email": self.email,
            "phone_number": self.phone_number,
            "role": self.role_name,
            "status": self.status,
            "preferred_language": self.preferred_language,
            "last_login_at": self.last_login_at.isoformat() if self.last_login_at else None,
            "created_at": self.created_at.isoformat(),
        }
        if include_farmer and self.farmer_profile:
            data["farmer"] = self.farmer_profile.to_dict()
        return data
