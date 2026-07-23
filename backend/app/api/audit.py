"""Audit log viewer — Super Admin only."""
from flask import Blueprint, request
from app.models.logs import AuditLog
from app.models.role import SUPER_ADMIN
from app.utils.responses import paginated
from app.utils.decorators import roles_required

bp = Blueprint("audit", __name__, url_prefix="/api/v1/audit-logs")


@bp.get("")
@roles_required(SUPER_ADMIN)
def list_audit_logs():
    page = request.args.get("page", 1, type=int)
    per_page = min(request.args.get("per_page", 50, type=int), 200)
    q = AuditLog.query.order_by(AuditLog.created_at.desc())
    total = q.count()
    items = q.offset((page - 1) * per_page).limit(per_page).all()
    return paginated([a.to_dict() for a in items], page, per_page, total)
