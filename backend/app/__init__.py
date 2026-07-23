"""Application factory."""
import os
import logging
from flask import Flask
from config import Config
from app.extensions import db, migrate, jwt, cors, limiter


def create_app(config_class=Config):
    app = Flask(__name__)
    app.config.from_object(config_class)

    os.makedirs(app.config["UPLOAD_FOLDER"], exist_ok=True)

    db.init_app(app)
    migrate.init_app(app, db)
    jwt.init_app(app)
    cors.init_app(app, resources={r"/api/*": {"origins": "*"}})
    limiter.init_app(app)

    logging.basicConfig(level=logging.INFO)

    with app.app_context():
        from app import models  # noqa: F401  (registers SQLAlchemy metadata)
        from app.api import register_blueprints
        register_blueprints(app)
        from app.utils.jwt_callbacks import register_jwt_callbacks
        register_jwt_callbacks(jwt)
        from app.api.errors import register_error_handlers
        register_error_handlers(app)

    return app
