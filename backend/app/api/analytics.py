"""Analytics dashboards: today/weekly/monthly/yearly counts, confidence stats, trends."""
from datetime import date, timedelta
from flask import Blueprint, request
from sqlalchemy import func
from app.extensions import db
from app.models.analytics import AnalyticsDaily
from app.models.detection import Detection
from app.utils.decorators import any_authenticated, get_current_user
from app.models.role import FARMER
from app.utils.responses import ok

bp = Blueprint("analytics", __name__, url_prefix="/api/v1/analytics")


def _farmer_scope():
    user = get_current_user()
    if user.role_name == FARMER:
        farmer = user.farmer_profile
        return farmer.id if farmer else -1
    return None  # admins see all farms unless farmer_id query param is given


@bp.get("/summary")
@any_authenticated
def summary():
    farmer_id = _farmer_scope() or request.args.get("farmer_id", type=int)
    today = date.today()
    week_start = today - timedelta(days=today.weekday())
    month_start = today.replace(day=1)
    year_start = today.replace(month=1, day=1)

    def count_since(start_date):
        q = db.session.query(func.count(Detection.id)).filter(Detection.detection_date >= start_date)
        if farmer_id:
            q = q.filter(Detection.farmer_id == farmer_id)
        return q.scalar() or 0

    q_conf = db.session.query(func.avg(Detection.confidence), func.max(Detection.confidence))
    if farmer_id:
        q_conf = q_conf.filter(Detection.farmer_id == farmer_id)
    avg_conf, max_conf = q_conf.first()

    last_q = db.session.query(Detection).order_by(Detection.created_at.desc())
    if farmer_id:
        last_q = last_q.filter(Detection.farmer_id == farmer_id)
    last = last_q.first()

    return ok({
        "today_count": count_since(today),
        "weekly_count": count_since(week_start),
        "monthly_count": count_since(month_start),
        "yearly_count": count_since(year_start),
        "average_confidence": round(avg_conf or 0, 4),
        "max_confidence": round(max_conf or 0, 4),
        "last_detection": last.to_dict() if last else None,
    })


@bp.get("/trends")
@any_authenticated
def trends():
    """Daily detection counts over the requested window, for line/bar charts."""
    farmer_id = _farmer_scope() or request.args.get("farmer_id", type=int)
    days = min(request.args.get("days", 30, type=int), 365)
    start_date = date.today() - timedelta(days=days - 1)

    q = AnalyticsDaily.query.filter(AnalyticsDaily.date >= start_date)
    if farmer_id:
        q = q.filter(AnalyticsDaily.farmer_id == farmer_id)
    rows = q.order_by(AnalyticsDaily.date.asc()).all()
    return ok([r.to_dict() for r in rows])


@bp.get("/peak-hours")
@any_authenticated
def peak_hours():
    """Detection frequency bucketed by hour-of-day (0-23), for a bar chart."""
    farmer_id = _farmer_scope() or request.args.get("farmer_id", type=int)
    q = db.session.query(func.extract("hour", Detection.detection_time).label("hour"), func.count(Detection.id))
    if farmer_id:
        q = q.filter(Detection.farmer_id == farmer_id)
    rows = q.group_by("hour").order_by("hour").all()
    return ok([{"hour": int(h), "count": c} for h, c in rows])


@bp.get("/alarm-breakdown")
@any_authenticated
def alarm_breakdown():
    """Counts grouped by alarm_status, for a pie chart."""
    farmer_id = _farmer_scope() or request.args.get("farmer_id", type=int)
    q = db.session.query(Detection.alarm_status, func.count(Detection.id))
    if farmer_id:
        q = q.filter(Detection.farmer_id == farmer_id)
    rows = q.group_by(Detection.alarm_status).all()
    return ok([{"status": status, "count": c} for status, c in rows])
