"""Authentication: JWT login/refresh, farmer self-registration, password management."""
from datetime import datetime, timezone
from flask import Blueprint, request, g
from flask_jwt_extended import create_access_token, create_refresh_token, jwt_required, get_jwt_identity

from app.extensions import db, limiter
from app.models.user import User, ACCOUNT_ACTIVE, ACCOUNT_PENDING
from app.models.role import Role, FARMER
from app.models.farmer import Farmer, FARMER_PENDING
from app.models.logs import AuditLog
from app.utils.responses import ok, error, created
from app.utils.validators import require_fields, is_valid_phone, ValidationError
from app.utils.decorators import any_authenticated, get_current_user

bp = Blueprint("auth", __name__, url_prefix="/api/v1/auth")


def _issue_tokens(user: User):
    extra_claims = {"role": user.role_name, "status": user.status}
    access = create_access_token(identity=str(user.id), additional_claims=extra_claims)
    refresh = create_refresh_token(identity=str(user.id), additional_claims=extra_claims)
    return access, refresh


@bp.post("/register")
@limiter.limit("10 per hour")
def register_farmer():
    """Public self-registration for Farmer/Client accounts. Starts as PENDING."""
    payload = request.get_json(force=True, silent=True) or {}
    require_fields(payload, ["full_name", "phone_number", "password", "confirm_password", "farm_name", "username"])

    if payload["password"] != payload["confirm_password"]:
        raise ValidationError({"confirm_password": "Passwords do not match"})
    if len(payload["password"]) < 8:
        raise ValidationError({"password": "Password must be at least 8 characters"})
    if not is_valid_phone(payload["phone_number"]):
        raise ValidationError({"phone_number": "Invalid phone number"})
    if User.query.filter_by(username=payload["username"]).first():
        raise ValidationError({"username": "Username already taken"})
    if User.query.filter_by(phone_number=payload["phone_number"]).first():
        raise ValidationError({"phone_number": "Phone number already registered"})

    role = Role.query.filter_by(name=FARMER).first()
    user = User(
        role_id=role.id,
        full_name=payload["full_name"],
        username=payload["username"],
        email=payload.get("email") or None,
        phone_number=payload["phone_number"],
        status=ACCOUNT_PENDING,
    )
    user.set_password(payload["password"])
    db.session.add(user)
    db.session.flush()

    farmer = Farmer(
        user_id=user.id,
        farm_name=payload["farm_name"],
        address=payload.get("address"),
        province=payload.get("province"),
        district=payload.get("district"),
        municipality=payload.get("municipality"),
        ward=payload.get("ward"),
        status=FARMER_PENDING,
    )
    db.session.add(farmer)
    db.session.commit()

    return created(
        {"user": user.to_dict(include_farmer=True)},
        message="Registration submitted. Your account is pending admin approval.",
    )


@bp.post("/login")
@limiter.limit("20 per hour")
def login():
    payload = request.get_json(force=True, silent=True) or {}
    require_fields(payload, ["username", "password"])

    user = User.query.filter(
        (User.username == payload["username"]) | (User.phone_number == payload["username"]) | (User.email == payload["username"])
    ).first()

    if not user or not user.check_password(payload["password"]):
        return error("Invalid username or password", status=401)

    if user.status == ACCOUNT_PENDING:
        return error("Your account is pending admin approval", status=403)
    if user.status != ACCOUNT_ACTIVE:
        return error(f"Your account is {user.status}. Contact the administrator.", status=403)

    if user.role_name == FARMER and user.farmer_profile and user.farmer_profile.status != "approved":
        return error(f"Your farmer profile is {user.farmer_profile.status}", status=403)

    user.last_login_at = datetime.now(timezone.utc)
    db.session.add(AuditLog(user_id=user.id, action="login", entity_type="user", entity_id=str(user.id),
                             ip_address=request.remote_addr))
    db.session.commit()

    access, refresh = _issue_tokens(user)
    return ok({
        "access_token": access,
        "refresh_token": refresh,
        "user": user.to_dict(include_farmer=True),
    }, message="Login successful")


@bp.post("/refresh")
@jwt_required(refresh=True)
def refresh():
    user_id = get_jwt_identity()
    user = User.query.get(int(user_id))
    if not user or user.status != ACCOUNT_ACTIVE:
        return error("Account is not active", status=403)
    access, _ = _issue_tokens(user)
    return ok({"access_token": access}, message="Token refreshed")


@bp.get("/me")
@any_authenticated
def me():
    user = get_current_user()
    if not user:
        return error("User not found", status=404)
    return ok({"user": user.to_dict(include_farmer=True)})


@bp.post("/change-password")
@any_authenticated
def change_password():
    payload = request.get_json(force=True, silent=True) or {}
    require_fields(payload, ["current_password", "new_password"])
    user = get_current_user()
    if not user.check_password(payload["current_password"]):
        return error("Current password is incorrect", status=401)
    if len(payload["new_password"]) < 8:
        raise ValidationError({"new_password": "Password must be at least 8 characters"})
    user.set_password(payload["new_password"])
    db.session.add(AuditLog(user_id=user.id, action="change_password", entity_type="user", entity_id=str(user.id)))
    db.session.commit()
    return ok(message="Password changed successfully")


@bp.post("/forgot-password")
@limiter.limit("5 per hour")
def forgot_password():
    """Generates a short-lived reset token. Delivery (SMS/email) is handled by
    notification_service; here we always respond generically to avoid
    leaking which accounts exist."""
    payload = request.get_json(force=True, silent=True) or {}
    require_fields(payload, ["username_or_phone"])
    user = User.query.filter(
        (User.username == payload["username_or_phone"]) | (User.phone_number == payload["username_or_phone"])
    ).first()
    if user:
        from flask_jwt_extended import create_access_token
        reset_token = create_access_token(
            identity=str(user.id), additional_claims={"purpose": "password_reset"},
            expires_delta=__import__("datetime").timedelta(minutes=15),
        )
        if user.phone_number:
            from app.services.sms_service import sms_service
            sms_service.send(user.phone_number, f"Your Monkey Detection password reset code: {reset_token[-6:]}")
    return ok(message="If the account exists, reset instructions have been sent.")


@bp.post("/reset-password")
def reset_password():
    from flask_jwt_extended import decode_token
    payload = request.get_json(force=True, silent=True) or {}
    require_fields(payload, ["reset_token", "new_password"])
    try:
        decoded = decode_token(payload["reset_token"])
    except Exception:
        return error("Invalid or expired reset token", status=400)
    if decoded.get("purpose") != "password_reset":
        return error("Invalid reset token", status=400)
    user = User.query.get(int(decoded["sub"]))
    if not user:
        return error("User not found", status=404)
    if len(payload["new_password"]) < 8:
        raise ValidationError({"new_password": "Password must be at least 8 characters"})
    user.set_password(payload["new_password"])
    db.session.commit()
    return ok(message="Password reset successfully")
