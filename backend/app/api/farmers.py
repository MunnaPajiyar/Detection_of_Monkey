"""Farmer profile management: admin approval workflow, phone numbers, telegram subscribers."""
from datetime import datetime, timezone
from flask import Blueprint, request, g
from app.extensions import db
from app.models.farmer import Farmer, FarmerPhone, TelegramSubscriber, FARMER_APPROVED, FARMER_REJECTED
from app.models.role import SUPER_ADMIN, ADMIN, FARMER
from app.models.logs import AuditLog
from app.utils.responses import ok, error, paginated
from app.utils.validators import require_fields, is_valid_phone, ValidationError
from app.utils.decorators import roles_required, any_authenticated, get_current_user

bp = Blueprint("farmers", __name__, url_prefix="/api/v1/farmers")


@bp.get("")
@roles_required(SUPER_ADMIN, ADMIN)
def list_farmers():
    page = request.args.get("page", 1, type=int)
    per_page = min(request.args.get("per_page", 20, type=int), 100)
    status = request.args.get("status")
    q = Farmer.query
    if status:
        q = q.filter_by(status=status)
    total = q.count()
    farmers = q.order_by(Farmer.created_at.desc()).offset((page - 1) * per_page).limit(per_page).all()
    return paginated([f.to_dict() for f in farmers], page, per_page, total)


@bp.get("/me")
@roles_required(FARMER)
def my_profile():
    user = get_current_user()
    if not user.farmer_profile:
        return error("Farmer profile not found", status=404)
    return ok({"farmer": user.farmer_profile.to_dict()})


@bp.post("/<int:farmer_id>/approve")
@roles_required(SUPER_ADMIN, ADMIN)
def approve_farmer(farmer_id):
    farmer = Farmer.query.get_or_404(farmer_id)
    farmer.status = FARMER_APPROVED
    farmer.approved_by = g.current_user_id
    farmer.approved_at = datetime.now(timezone.utc)
    farmer.user.status = "active"
    db.session.add(AuditLog(user_id=g.current_user_id, action="approve_farmer", entity_type="farmer", entity_id=str(farmer_id)))
    db.session.commit()
    return ok({"farmer": farmer.to_dict()}, message="Farmer approved")


@bp.post("/<int:farmer_id>/reject")
@roles_required(SUPER_ADMIN, ADMIN)
def reject_farmer(farmer_id):
    payload = request.get_json(force=True, silent=True) or {}
    farmer = Farmer.query.get_or_404(farmer_id)
    farmer.status = FARMER_REJECTED
    farmer.rejection_reason = payload.get("reason", "Not specified")
    db.session.add(AuditLog(user_id=g.current_user_id, action="reject_farmer", entity_type="farmer", entity_id=str(farmer_id)))
    db.session.commit()
    return ok({"farmer": farmer.to_dict()}, message="Farmer rejected")


@bp.post("/me/phones")
@roles_required(FARMER)
def add_phone():
    payload = request.get_json(force=True, silent=True) or {}
    require_fields(payload, ["phone_number"])
    if not is_valid_phone(payload["phone_number"]):
        raise ValidationError({"phone_number": "Invalid phone number"})
    farmer = get_current_user().farmer_profile
    phone = FarmerPhone(farmer_id=farmer.id, phone_number=payload["phone_number"], label=payload.get("label"))
    db.session.add(phone)
    db.session.commit()
    return ok({"phones": [p.to_dict() for p in farmer.phone_numbers]}, message="Phone number added")


@bp.delete("/me/phones/<int:phone_id>")
@roles_required(FARMER)
def remove_phone(phone_id):
    farmer = get_current_user().farmer_profile
    phone = FarmerPhone.query.filter_by(id=phone_id, farmer_id=farmer.id).first_or_404()
    db.session.delete(phone)
    db.session.commit()
    return ok(message="Phone number removed")


@bp.post("/me/telegram")
@roles_required(FARMER)
def add_telegram_subscriber():
    payload = request.get_json(force=True, silent=True) or {}
    require_fields(payload, ["chat_id"])
    farmer = get_current_user().farmer_profile
    sub = TelegramSubscriber(
        farmer_id=farmer.id, chat_id=str(payload["chat_id"]),
        chat_type=payload.get("chat_type", "user"), label=payload.get("label"),
    )
    db.session.add(sub)
    db.session.commit()
    return ok({"subscribers": [s.to_dict() for s in farmer.telegram_subscribers]}, message="Telegram subscriber added")
