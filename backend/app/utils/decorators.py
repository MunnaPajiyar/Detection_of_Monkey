"""RBAC decorators built on top of Flask-JWT-Extended."""
from functools import wraps
from flask import g
from flask_jwt_extended import verify_jwt_in_request, get_jwt, get_jwt_identity
from app.utils.responses import error
from app.models.user import User


def roles_required(*allowed_roles):
    """Restrict an endpoint to one or more role names (super_admin, admin, farmer)."""

    def decorator(fn):
        @wraps(fn)
        def wrapper(*args, **kwargs):
            verify_jwt_in_request()
            claims = get_jwt()
            role = claims.get("role")
            if role not in allowed_roles:
                return error("You do not have permission to perform this action", status=403)
            g.current_user_id = int(get_jwt_identity())
            g.current_role = role
            return fn(*args, **kwargs)

        return wrapper

    return decorator


def any_authenticated(fn):
    """Any logged-in, active user (any role)."""

    @wraps(fn)
    def wrapper(*args, **kwargs):
        verify_jwt_in_request()
        g.current_user_id = int(get_jwt_identity())
        g.current_role = get_jwt().get("role")
        return fn(*args, **kwargs)

    return wrapper


def get_current_user() -> User | None:
    user_id = getattr(g, "current_user_id", None)
    if not user_id:
        return None
    return User.query.get(user_id)


def device_api_key_required(fn):
    """Authenticates a Raspberry Pi device using its per-device API key header."""

    @wraps(fn)
    def wrapper(*args, **kwargs):
        from flask import request
        from app.models.device import Device

        api_key = request.headers.get("X-Device-Api-Key")
        if not api_key:
            return error("Missing X-Device-Api-Key header", status=401)
        device = Device.query.filter_by(api_key=api_key, is_active=True).first()
        if not device:
            return error("Invalid device API key", status=401)
        g.device = device
        return fn(*args, **kwargs)

    return wrapper
