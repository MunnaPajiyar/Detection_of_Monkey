"""Detection ingest (from Raspberry Pi), live polling, history, and image serving.

This module is where the "always shows the newest image" bug fix lives:
  * every image gets a globally-unique filename (see image_service)
  * /images/<filename> is served with strong cache-busting headers
  * /latest returns the detection `id`; the Flutter client is expected to
    compare it against the last seen id and only then re-fetch the image
  * history writes are append-only (DetectionHistory), one row per event,
    so polling never creates duplicate history entries
"""
import os
from datetime import datetime
from flask import Blueprint, request, g, send_from_directory, current_app
from app.extensions import db
from app.models.detection import Detection, DetectionImage, DetectionHistory
from app.models.role import SUPER_ADMIN, ADMIN, FARMER
from app.services.detection_service import create_detection, close_detection
from app.services.image_service import delete_image_file
from app.utils.responses import ok, error, created, paginated
from app.utils.validators import ValidationError
from app.utils.decorators import roles_required, any_authenticated, get_current_user, device_api_key_required

bp = Blueprint("detections", __name__, url_prefix="/api/v1/detections")


def _scope_query(q):
    user = get_current_user()
    if user.role_name == FARMER:
        farmer = user.farmer_profile
        q = q.filter(Detection.farmer_id == (farmer.id if farmer else -1))
    return q


@bp.post("")
@device_api_key_required
def ingest_detection():
    """Raspberry Pi -> Flask. multipart/form-data with fields:
    image (file), confidence (float 0-1), object_name (optional), latitude/longitude (optional)
    """
    device = g.device
    if "image" not in request.files:
        raise ValidationError({"image": "Image file is required"})
    try:
        confidence = float(request.form.get("confidence", "0"))
    except ValueError:
        raise ValidationError({"confidence": "Must be a number between 0 and 1"})
    if not (0 <= confidence <= 1):
        raise ValidationError({"confidence": "Must be between 0 and 1"})
    if confidence < device.confidence_threshold:
        return error(
            f"Confidence {confidence} is below device threshold {device.confidence_threshold}; not recorded",
            status=422,
        )

    detection = create_detection(
        device=device,
        image_file=request.files["image"],
        confidence=confidence,
        object_name=request.form.get("object_name", "monkey"),
        latitude=request.form.get("latitude", type=float),
        longitude=request.form.get("longitude", type=float),
    )
    return created({"detection": detection.to_dict(base_url=current_app.config["PUBLIC_BASE_URL"])},
                   message="Detection recorded")


@bp.post("/<public_id>/close")
@device_api_key_required
def close_detection_endpoint(public_id):
    """Raspberry Pi -> Flask, called once the monkey has been gone for the
    configured disappear-timeout and the alarm has stopped playing."""
    detection = Detection.query.filter_by(public_id=public_id, device_id=g.device.id).first_or_404()
    close_detection(detection)
    return ok({"detection": detection.to_dict(base_url=current_app.config["PUBLIC_BASE_URL"])},
              message="Detection closed")


@bp.get("/latest")
@any_authenticated
def latest_detection():
    q = _scope_query(Detection.query)
    device_uid = request.args.get("device_id")
    if device_uid:
        from app.models.device import Device
        device = Device.query.filter_by(device_uid=device_uid).first()
        q = q.filter(Detection.device_id == (device.id if device else -1))

    detection = q.order_by(Detection.created_at.desc()).first()
    if not detection:
        return ok(None, message="No detections yet")

    resp = ok({"detection": detection.to_dict(base_url=current_app.config["PUBLIC_BASE_URL"])})
    resp[0].headers["Cache-Control"] = "no-store, no-cache, must-revalidate"
    return resp


@bp.get("")
@any_authenticated
def list_detections():
    page = request.args.get("page", 1, type=int)
    per_page = min(request.args.get("per_page", 20, type=int), 100)
    search = request.args.get("search")
    date_from = request.args.get("date_from")
    date_to = request.args.get("date_to")
    min_confidence = request.args.get("min_confidence", type=float)

    q = _scope_query(Detection.query)
    if search:
        like = f"%{search}%"
        q = q.filter(Detection.object_name.ilike(like))
    if date_from:
        q = q.filter(Detection.detection_date >= datetime.strptime(date_from, "%Y-%m-%d").date())
    if date_to:
        q = q.filter(Detection.detection_date <= datetime.strptime(date_to, "%Y-%m-%d").date())
    if min_confidence is not None:
        q = q.filter(Detection.confidence >= min_confidence)

    total = q.count()
    items = q.order_by(Detection.created_at.desc()).offset((page - 1) * per_page).limit(per_page).all()
    base = current_app.config["PUBLIC_BASE_URL"]
    return paginated([d.to_dict(base_url=base) for d in items], page, per_page, total)


@bp.delete("/<public_id>")
@any_authenticated
def delete_detection(public_id):
    q = _scope_query(Detection.query)
    detection = q.filter_by(public_id=public_id).first_or_404()
    for image in detection.images:
        delete_image_file(image.filename)
    db.session.delete(detection)
    db.session.commit()
    return ok(message="Detection deleted")


@bp.delete("")
@any_authenticated
def delete_all_detections():
    q = _scope_query(Detection.query)
    detections = q.all()
    for detection in detections:
        for image in detection.images:
            delete_image_file(image.filename)
        db.session.delete(detection)
    db.session.commit()
    return ok(message=f"{len(detections)} detection(s) deleted")


@bp.get("/images/<path:filename>")
def serve_image(filename):
    """Serves a detection image. Filenames are unique-per-event so long-lived
    caching is safe; the `?v=` query param on the URL still forces Flutter's
    CachedNetworkImage to treat every new detection as a distinct cache key."""
    upload_folder = current_app.config["UPLOAD_FOLDER"]
    if not os.path.exists(os.path.join(upload_folder, filename)):
        return error("Image not found", status=404)
    response = send_from_directory(upload_folder, filename, conditional=True)
    response.headers["Cache-Control"] = "public, max-age=31536000, immutable"
    return response
