"""Cloud backup: uploads detection images / DB dumps / reports to S3 or Firebase Storage."""
import os
import subprocess
from datetime import datetime, timezone
from flask import current_app


class BackupService:
    def is_enabled(self) -> bool:
        from app.models.settings import Setting
        setting = Setting.query.filter_by(farmer_id=None, key="cloud_backup_enabled").first()
        if setting is not None:
            return setting.value.strip().lower() == "true"
        return current_app.config.get("BACKUP_ENABLED", False)

    def _provider(self) -> str:
        from app.models.settings import Setting
        setting = Setting.query.filter_by(farmer_id=None, key="cloud_backup_provider").first()
        return (setting.value if setting else current_app.config.get("BACKUP_PROVIDER", "s3")).lower()

    def upload_file(self, local_path: str, remote_key: str) -> str | None:
        """Uploads a single file to the configured provider, returns its public/remote URL."""
        if not self.is_enabled():
            return None
        provider = self._provider()
        if provider == "firebase":
            return self._upload_firebase(local_path, remote_key)
        return self._upload_s3(local_path, remote_key)

    def _upload_s3(self, local_path: str, remote_key: str):
        import boto3
        bucket = current_app.config["AWS_S3_BUCKET"]
        if not bucket:
            return None
        client = boto3.client(
            "s3",
            aws_access_key_id=current_app.config["AWS_ACCESS_KEY_ID"],
            aws_secret_access_key=current_app.config["AWS_SECRET_ACCESS_KEY"],
            region_name=current_app.config["AWS_REGION"],
        )
        client.upload_file(local_path, bucket, remote_key)
        return f"https://{bucket}.s3.{current_app.config['AWS_REGION']}.amazonaws.com/{remote_key}"

    def _upload_firebase(self, local_path: str, remote_key: str):
        import firebase_admin
        from firebase_admin import credentials, storage
        cred_path = current_app.config.get("FIREBASE_CREDENTIALS_JSON")
        bucket_name = current_app.config.get("FIREBASE_STORAGE_BUCKET")
        if not (cred_path and bucket_name):
            return None
        if not firebase_admin._apps:
            firebase_admin.initialize_app(credentials.Certificate(cred_path), {"storageBucket": bucket_name})
        bucket = storage.bucket()
        blob = bucket.blob(remote_key)
        blob.upload_from_filename(local_path)
        blob.make_public()
        return blob.public_url

    def backup_detection_image(self, detection_image) -> None:
        """Best-effort background-style backup of one detection image; never raises."""
        try:
            remote_key = f"detections/{detection_image.filename}"
            url = self.upload_file(detection_image.local_path, remote_key)
            if url:
                detection_image.cloud_image_url = url
        except Exception:
            current_app.logger.exception("Cloud backup of detection image failed")

    def create_full_backup(self, created_by_user_id: int, scope: str = "full"):
        """Dumps the Postgres DB (if scope includes 'database') and uploads it + a
        summary manifest to the configured cloud provider. Returns a Backup row."""
        from app.extensions import db
        from app.models.backup import Backup

        record = Backup(type="manual", provider=self._provider(), scope=scope,
                         created_by=created_by_user_id, status="pending")
        db.session.add(record)
        db.session.flush()

        try:
            backup_dir = os.path.join(current_app.config["UPLOAD_FOLDER"], "..", "backups")
            os.makedirs(backup_dir, exist_ok=True)
            stamp = datetime.now(timezone.utc).strftime("%Y%m%d_%H%M%S")
            dump_path = os.path.join(backup_dir, f"db_backup_{stamp}.sql")

            if scope in ("full", "database"):
                db_url = current_app.config["SQLALCHEMY_DATABASE_URI"]
                subprocess.run(["pg_dump", db_url, "-f", dump_path], check=True, timeout=300)
                record.file_path = dump_path
                record.size_bytes = os.path.getsize(dump_path)
                remote_url = self.upload_file(dump_path, f"backups/{os.path.basename(dump_path)}")
                record.remote_url = remote_url

            record.status = "success"
            record.completed_at = datetime.now(timezone.utc)
        except Exception as exc:
            record.status = "failed"
            record.error_message = str(exc)[:2000]
        db.session.commit()
        return record


backup_service = BackupService()
