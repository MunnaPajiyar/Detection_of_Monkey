from app.utils.responses import error
from app.utils.validators import ValidationError


def register_error_handlers(app):
    @app.errorhandler(ValidationError)
    def handle_validation_error(e):
        return error("Validation failed", status=422, errors=e.errors)

    @app.errorhandler(404)
    def handle_404(e):
        return error("Resource not found", status=404)

    @app.errorhandler(405)
    def handle_405(e):
        return error("Method not allowed", status=405)

    @app.errorhandler(413)
    def handle_413(e):
        return error("Uploaded file is too large", status=413)

    @app.errorhandler(500)
    def handle_500(e):
        app.logger.exception("Unhandled server error")
        return error("Internal server error", status=500)
