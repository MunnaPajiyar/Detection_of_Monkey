"""In-app notification feed + FCM device token registration."""
from flask import Blueprint, request, g
from app.extensions import db
from app.models.notification import Notification, DeviceToken
from app.utils.responses import ok, paginated
from app.utils.validators import require_fields
from app.utils.decorators import any_authenticated, get_current_user

bp = Blueprint("notifications", __name__, url_prefix="/api/v1/notifications")


@bp.get("")
@any_authenticated
def list_notifications():
    page = request.args.get("page", 1, type=int)
    per_page = min(request.args.get("per_page", 20, type=int), 100)
    q = Notification.query.filter_by(user_id=g.current_user_id).order_by(Notification.created_at.desc())
    total = q.count()
    items = q.offset((page - 1) * per_page).limit(per_page).all()
    return paginated([n.to_dict() for n in items], page, per_page, total)


@bp.post("/<int:notification_id>/read")
@any_authenticated
def mark_read(notification_id):
    notif = Notification.query.filter_by(id=notification_id, user_id=g.current_user_id).first_or_404()
    notif.is_read = True
    db.session.commit()
    return ok(message="Marked as read")


@bp.post("/read-all")
@any_authenticated
def mark_all_read():
    Notification.query.filter_by(user_id=g.current_user_id, is_read=False).update({"is_read": True})
    db.session.commit()
    return ok(message="All notifications marked as read")


@bp.post("/device-token")
@any_authenticated
def register_device_token():
    payload = request.get_json(force=True, silent=True) or {}
    require_fields(payload, ["fcm_token"])
    existing = DeviceToken.query.filter_by(user_id=g.current_user_id, fcm_token=payload["fcm_token"]).first()
    if not existing:
        db.session.add(DeviceToken(
            user_id=g.current_user_id, fcm_token=payload["fcm_token"], platform=payload.get("platform", "android"),
        ))
        db.session.commit()
    return ok(message="Device token registered")
