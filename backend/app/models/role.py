from app.extensions import db
from app.models.base import TimestampMixin

# Fixed role slugs used across the app for RBAC checks.
SUPER_ADMIN = "super_admin"
ADMIN = "admin"
FARMER = "farmer"

ALL_ROLES = (SUPER_ADMIN, ADMIN, FARMER)


class Role(db.Model, TimestampMixin):
    __tablename__ = "roles"

    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(30), unique=True, nullable=False)
    description = db.Column(db.String(255))

    users = db.relationship("User", back_populates="role", lazy="dynamic")

    def to_dict(self):
        return {"id": self.id, "name": self.name, "description": self.description}
