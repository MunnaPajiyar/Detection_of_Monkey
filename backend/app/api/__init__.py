"""Registers every API blueprint on the Flask app."""
from flask import Blueprint, jsonify


def register_blueprints(app):
    from app.api import auth, users, farmers, devices, detections, analytics, settings, reports, notifications, backups, audit

    health_bp = Blueprint("health", __name__)

    @health_bp.get("/api/v1/health")
    def health():
        return jsonify({"success": True, "message": "Monkey Detection API is running", "status": "ok"})

    app.register_blueprint(health_bp)
    app.register_blueprint(auth.bp)
    app.register_blueprint(users.bp)
    app.register_blueprint(farmers.bp)
    app.register_blueprint(devices.bp)
    app.register_blueprint(detections.bp)
    app.register_blueprint(analytics.bp)
    app.register_blueprint(settings.bp)
    app.register_blueprint(reports.bp)
    app.register_blueprint(notifications.bp)
    app.register_blueprint(backups.bp)
    app.register_blueprint(audit.bp)
