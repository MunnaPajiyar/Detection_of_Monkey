"""Exportable PDF / CSV / Excel detection reports."""
from datetime import datetime
from flask import Blueprint, request, send_file
from app.models.detection import Detection
from app.models.role import FARMER
from app.services import report_service
from app.utils.decorators import any_authenticated, get_current_user

bp = Blueprint("reports", __name__, url_prefix="/api/v1/reports")


def _query_detections():
    user = get_current_user()
    q = Detection.query
    if user.role_name == FARMER:
        farmer = user.farmer_profile
        q = q.filter(Detection.farmer_id == (farmer.id if farmer else -1))
    elif request.args.get("farmer_id"):
        q = q.filter(Detection.farmer_id == request.args.get("farmer_id", type=int))

    if request.args.get("date_from"):
        q = q.filter(Detection.detection_date >= datetime.strptime(request.args["date_from"], "%Y-%m-%d").date())
    if request.args.get("date_to"):
        q = q.filter(Detection.detection_date <= datetime.strptime(request.args["date_to"], "%Y-%m-%d").date())
    return q.order_by(Detection.created_at.desc()).limit(5000).all()


@bp.get("/pdf")
@any_authenticated
def export_pdf():
    detections = _query_detections()
    buf = report_service.generate_pdf(detections)
    return send_file(buf, mimetype="application/pdf", as_attachment=True,
                      download_name=f"monkey_detection_report_{datetime.now().strftime('%Y%m%d_%H%M%S')}.pdf")


@bp.get("/csv")
@any_authenticated
def export_csv():
    detections = _query_detections()
    buf = report_service.generate_csv(detections)
    return send_file(buf, mimetype="text/csv", as_attachment=True,
                      download_name=f"monkey_detection_report_{datetime.now().strftime('%Y%m%d_%H%M%S')}.csv")


@bp.get("/excel")
@any_authenticated
def export_excel():
    detections = _query_detections()
    buf = report_service.generate_excel(detections)
    return send_file(buf, mimetype="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                      as_attachment=True,
                      download_name=f"monkey_detection_report_{datetime.now().strftime('%Y%m%d_%H%M%S')}.xlsx")
