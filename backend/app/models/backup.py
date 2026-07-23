from app.extensions import db
from app.models.base import TimestampMixin


class Backup(db.Model, TimestampMixin):
    __tablename__ = "backups"

    id = db.Column(db.Integer, primary_key=True)
    type = db.Column(db.String(20), default="manual")  # manual | scheduled
    provider = db.Column(db.String(20), default="s3")  # s3 | firebase
    scope = db.Column(db.String(30), default="full")  # full | images | database | reports
    file_path = db.Column(db.String(500), nullable=True)
    remote_url = db.Column(db.String(500), nullable=True)
    status = db.Column(db.String(20), default="pending")  # pending | success | failed
    size_bytes = db.Column(db.BigInteger, default=0)
    error_message = db.Column(db.Text, nullable=True)
    created_by = db.Column(db.Integer, db.ForeignKey("users.id"), nullable=True)
    completed_at = db.Column(db.DateTime(timezone=True), nullable=True)

    def to_dict(self):
        return {
            "id": self.id,
            "type": self.type,
            "provider": self.provider,
            "scope": self.scope,
            "remote_url": self.remote_url,
            "status": self.status,
            "size_bytes": self.size_bytes,
            "created_at": self.created_at.isoformat(),
            "completed_at": self.completed_at.isoformat() if self.completed_at else None,
        }
