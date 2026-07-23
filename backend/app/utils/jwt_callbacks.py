from app.utils.responses import error


def register_jwt_callbacks(jwt):
    @jwt.expired_token_loader
    def expired_token_callback(jwt_header, jwt_payload):
        return error("Token has expired, please login again", status=401)

    @jwt.invalid_token_loader
    def invalid_token_callback(reason):
        return error(f"Invalid token: {reason}", status=401)

    @jwt.unauthorized_loader
    def missing_token_callback(reason):
        return error(f"Authorization token required: {reason}", status=401)

    @jwt.revoked_token_loader
    def revoked_token_callback(jwt_header, jwt_payload):
        return error("Token has been revoked", status=401)
