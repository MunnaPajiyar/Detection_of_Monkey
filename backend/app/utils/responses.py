"""Standard, consistent JSON envelope for every API response."""
from flask import jsonify


def ok(data=None, message="Success", status=200, meta=None):
    body = {"success": True, "message": message, "data": data}
    if meta is not None:
        body["meta"] = meta
    return jsonify(body), status


def created(data=None, message="Created"):
    return ok(data, message, status=201)


def error(message="Something went wrong", status=400, errors=None):
    body = {"success": False, "message": message, "errors": errors}
    return jsonify(body), status


def paginated(items, page, per_page, total, message="Success"):
    return ok(
        data=items,
        message=message,
        meta={
            "page": page,
            "per_page": per_page,
            "total": total,
            "total_pages": (total + per_page - 1) // per_page if per_page else 0,
        },
    )
