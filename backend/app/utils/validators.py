"""Lightweight request payload validation helpers (no heavy schema framework needed)."""
import re

PHONE_RE = re.compile(r"^(\+977)?9\d{9}$|^\+?\d{7,15}$")
EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


class ValidationError(Exception):
    def __init__(self, errors: dict):
        self.errors = errors
        super().__init__(str(errors))


def require_fields(payload: dict, fields: list[str]):
    missing = [f for f in fields if not payload.get(f)]
    if missing:
        raise ValidationError({f: "This field is required" for f in missing})


def is_valid_phone(phone: str) -> bool:
    return bool(phone and PHONE_RE.match(phone.strip()))


def is_valid_email(email: str) -> bool:
    return bool(email and EMAIL_RE.match(email.strip()))


def is_allowed_image(filename: str) -> bool:
    return "." in filename and filename.rsplit(".", 1)[1].lower() in {"jpg", "jpeg", "png", "webp"}
