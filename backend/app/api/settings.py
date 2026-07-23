"""Global system settings (SMS/Telegram/backup toggles, defaults) — Admin/Super Admin only.
Farmers get a read-only effective-settings view via /settings/public.
"""
from flask import Blueprint, request, g
from app.extensions import db
from app.models.settings import Setting, DEFAULT_GLOBAL_SETTINGS
from app.models.role import SUPER_ADMIN, ADMIN
from app.models.logs import AuditLog
from app.utils.responses import ok
from app.utils.decorators import roles_required, any_authenticated

bp = Blueprint("settings", __name__, url_prefix="/api/v1/settings")


def _all_global_settings() -> dict:
    rows = Setting.query.filter_by(farmer_id=None).all()
    merged = dict(DEFAULT_GLOBAL_SETTINGS)
    merged.update({r.key: r.value for r in rows})
    return merged


@bp.get("")
@roles_required(SUPER_ADMIN, ADMIN)
def get_settings():
    return ok(_all_global_settings())


@bp.get("/public")
@any_authenticated
def get_public_settings():
    """Subset of settings safe to expose to the Flutter app (no secrets)."""
    settings = _all_global_settings()
    return ok({
        "default_confidence_threshold": settings.get("default_confidence_threshold"),
        "default_alarm_timeout_sec": settings.get("default_alarm_timeout_sec"),
        "default_alarm_source": settings.get("default_alarm_source"),
        "supported_languages": settings.get("supported_languages", "en,ne,mai").split(","),
    })


@bp.put("")
@roles_required(SUPER_ADMIN)
def update_settings():
    payload = request.get_json(force=True, silent=True) or {}
    for key, value in payload.items():
        row = Setting.query.filter_by(farmer_id=None, key=key).first()
        if row:
            row.value = str(value)
        else:
            db.session.add(Setting(farmer_id=None, key=key, value=str(value)))
    db.session.add(AuditLog(user_id=g.current_user_id, action="update_settings", entity_type="settings", details=payload))
    db.session.commit()
    return ok(_all_global_settings(), message="Settings updated")
