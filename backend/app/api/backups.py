"""Manual/scheduled cloud backup management — Super Admin only."""
from flask import Blueprint, request, g
from app.models.backup import Backup
from app.models.role import SUPER_ADMIN
from app.services.backup_service import backup_service
from app.utils.responses import ok, paginated
from app.utils.decorators import roles_required

bp = Blueprint("backups", __name__, url_prefix="/api/v1/backups")


@bp.get("")
@roles_required(SUPER_ADMIN)
def list_backups():
    page = request.args.get("page", 1, type=int)
    per_page = min(request.args.get("per_page", 20, type=int), 100)
    q = Backup.query.order_by(Backup.created_at.desc())
    total = q.count()
    items = q.offset((page - 1) * per_page).limit(per_page).all()
    return paginated([b.to_dict() for b in items], page, per_page, total)


@bp.post("/run")
@roles_required(SUPER_ADMIN)
def run_backup():
    payload = request.get_json(force=True, silent=True) or {}
    scope = payload.get("scope", "full")
    record = backup_service.create_full_backup(created_by_user_id=g.current_user_id, scope=scope)
    return ok({"backup": record.to_dict()}, message=f"Backup {record.status}")
