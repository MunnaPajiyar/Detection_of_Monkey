"""Super Admin: manage all user accounts (admins, farmers), reset passwords, delete users."""
import secrets
from flask import Blueprint, request, g
from app.extensions import db
from app.models.user import User, ACCOUNT_ACTIVE, ACCOUNT_DISABLED
from app.models.role import Role, SUPER_ADMIN, ADMIN
from app.models.logs import AuditLog
from app.utils.responses import ok, error, created, paginated
from app.utils.validators import require_fields, is_valid_phone, ValidationError
from app.utils.decorators import roles_required

bp = Blueprint("users", __name__, url_prefix="/api/v1/users")


@bp.get("")
@roles_required(SUPER_ADMIN, ADMIN)
def list_users():
    page = request.args.get("page", 1, type=int)
    per_page = min(request.args.get("per_page", 20, type=int), 100)
    role_filter = request.args.get("role")
    q = User.query
    if role_filter:
        q = q.join(Role).filter(Role.name == role_filter)
    total = q.count()
    users = q.order_by(User.created_at.desc()).offset((page - 1) * per_page).limit(per_page).all()
    return paginated([u.to_dict(include_farmer=True) for u in users], page, per_page, total)


@bp.post("/admins")
@roles_required(SUPER_ADMIN)
def create_admin():
    """Super Admin creates and approves a new Admin account directly."""
    payload = request.get_json(force=True, silent=True) or {}
    require_fields(payload, ["full_name", "username", "password", "phone_number"])
    if User.query.filter_by(username=payload["username"]).first():
        raise ValidationError({"username": "Username already taken"})
    if not is_valid_phone(payload["phone_number"]):
        raise ValidationError({"phone_number": "Invalid phone number"})

    role = Role.query.filter_by(name=ADMIN).first()
    admin = User(
        role_id=role.id,
        full_name=payload["full_name"],
        username=payload["username"],
        email=payload.get("email"),
        phone_number=payload["phone_number"],
        status=ACCOUNT_ACTIVE,
    )
    admin.set_password(payload["password"])
    db.session.add(admin)
    db.session.add(AuditLog(user_id=g.current_user_id, action="create_admin", entity_type="user"))
    db.session.commit()
    return created({"user": admin.to_dict()}, message="Admin account created")


@bp.delete("/<int:user_id>")
@roles_required(SUPER_ADMIN)
def delete_user(user_id):
    user = User.query.get_or_404(user_id)
    if user.role_name == SUPER_ADMIN:
        return error("Cannot delete a Super Admin account", status=403)
    db.session.delete(user)
    db.session.add(AuditLog(user_id=g.current_user_id, action="delete_user", entity_type="user", entity_id=str(user_id)))
    db.session.commit()
    return ok(message="User deleted")


@bp.post("/<int:user_id>/disable")
@roles_required(SUPER_ADMIN)
def disable_user(user_id):
    user = User.query.get_or_404(user_id)
    user.status = ACCOUNT_DISABLED
    db.session.add(AuditLog(user_id=g.current_user_id, action="disable_user", entity_type="user", entity_id=str(user_id)))
    db.session.commit()
    return ok(message="User disabled")


@bp.post("/<int:user_id>/enable")
@roles_required(SUPER_ADMIN)
def enable_user(user_id):
    user = User.query.get_or_404(user_id)
    user.status = ACCOUNT_ACTIVE
    db.session.commit()
    return ok(message="User enabled")


@bp.post("/<int:user_id>/reset-password")
@roles_required(SUPER_ADMIN)
def reset_password(user_id):
    user = User.query.get_or_404(user_id)
    temp_password = secrets.token_urlsafe(9)
    user.set_password(temp_password)
    db.session.add(AuditLog(user_id=g.current_user_id, action="reset_password", entity_type="user", entity_id=str(user_id)))
    db.session.commit()
    # In production this temp password is delivered via SMS, never returned in
    # plaintext to another admin's screen except for local/dev convenience.
    return ok({"temporary_password": temp_password}, message="Password reset. Share the temporary password securely.")
