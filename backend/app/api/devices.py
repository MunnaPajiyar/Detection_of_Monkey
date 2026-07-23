"""Raspberry Pi device registry, per-device configuration and heartbeat."""
from datetime import datetime, timezone, timedelta
from flask import Blueprint, request, g
from app.extensions import db
from app.models.device import Device, ALARM_SOURCES
from app.models.farmer import Farmer
from app.models.role import SUPER_ADMIN, ADMIN, FARMER
from app.models.logs import AuditLog
from app.utils.responses import ok, error, created
from app.utils.validators import require_fields, ValidationError
from app.utils.decorators import roles_required, any_authenticated, get_current_user, device_api_key_required

bp = Blueprint("devices", __name__, url_prefix="/api/v1/devices")

# A device is considered offline if no heartbeat/detection arrived within this window.
ONLINE_WINDOW_SEC = 30


def _scope_query(q):
    """Farmers only ever see their own device(s); admins/super admins see all."""
    user = get_current_user()
    if user.role_name == FARMER:
        farmer = user.farmer_profile
        q = q.filter(Device.farmer_id == (farmer.id if farmer else -1))
    return q


@bp.get("")
@any_authenticated
def list_devices():
    q = _scope_query(Device.query)
    devices = q.order_by(Device.created_at.desc()).all()
    result = []
    for d in devices:
        is_online = bool(d.last_seen_at and (datetime.now(timezone.utc) - d.last_seen_at) < timedelta(seconds=ONLINE_WINDOW_SEC))
        if d.is_online != is_online:
            d.is_online = is_online
    db.session.commit()
    return ok([d.to_dict() for d in devices])


@bp.post("")
@roles_required(SUPER_ADMIN, ADMIN)
def create_device():
    payload = request.get_json(force=True, silent=True) or {}
    require_fields(payload, ["name", "farmer_id"])
    farmer = Farmer.query.get(payload["farmer_id"])
    if not farmer:
        raise ValidationError({"farmer_id": "Farmer not found"})
    device = Device(
        name=payload["name"],
        farmer_id=farmer.id,
        ip_address=payload.get("ip_address"),
        confidence_threshold=payload.get("confidence_threshold", 0.80),
        alarm_disappear_timeout_sec=payload.get("alarm_disappear_timeout_sec", 3),
        alarm_source=payload.get("alarm_source", "raspberry_pi_speaker"),
    )
    db.session.add(device)
    db.session.add(AuditLog(user_id=g.current_user_id, action="create_device", entity_type="device"))
    db.session.commit()
    return created({"device": device.to_dict(), "api_key": device.api_key},
                   message="Device registered. Save the api_key — it is only shown once.")


@bp.patch("/<int:device_id>")
@roles_required(SUPER_ADMIN, ADMIN)
def update_device(device_id):
    device = Device.query.get_or_404(device_id)
    payload = request.get_json(force=True, silent=True) or {}

    if "alarm_source" in payload and payload["alarm_source"] not in ALARM_SOURCES:
        raise ValidationError({"alarm_source": f"Must be one of {ALARM_SOURCES}"})

    for field in ("name", "ip_address", "confidence_threshold", "alarm_disappear_timeout_sec",
                  "alarm_source", "alarm_volume", "is_active", "latitude", "longitude"):
        if field in payload:
            setattr(device, field, payload[field])

    db.session.add(AuditLog(user_id=g.current_user_id, action="update_device", entity_type="device", entity_id=str(device_id)))
    db.session.commit()
    return ok({"device": device.to_dict()}, message="Device updated")


@bp.delete("/<int:device_id>")
@roles_required(SUPER_ADMIN, ADMIN)
def delete_device(device_id):
    device = Device.query.get_or_404(device_id)
    db.session.delete(device)
    db.session.commit()
    return ok(message="Device deleted")


@bp.post("/heartbeat")
@device_api_key_required
def heartbeat():
    """Called every few seconds by the Raspberry Pi client to report it is alive."""
    device = g.device
    device.is_online = True
    device.last_seen_at = datetime.now(timezone.utc)
    payload = request.get_json(force=True, silent=True) or {}
    if "ip_address" in payload:
        device.ip_address = payload["ip_address"]
    db.session.commit()
    return ok({
        "confidence_threshold": device.confidence_threshold,
        "alarm_disappear_timeout_sec": device.alarm_disappear_timeout_sec,
        "alarm_source": device.alarm_source,
        "alarm_volume": device.alarm_volume,
    }, message="Heartbeat received")
