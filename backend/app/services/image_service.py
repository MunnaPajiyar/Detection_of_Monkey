"""Saves detection images to disk with guaranteed-unique filenames.

Every filename is unique per event (uuid4 + millisecond timestamp), which is
the root fix for the classic "app always shows the first image" bug: as long
as the backend never reuses a filename, and the Flutter client always keys
its cache/UI state off the (filename, detection id) pair instead of a fixed
path, the newest image can never be shadowed by a stale cached one.
"""
import os
import uuid
from datetime import datetime, timezone
from flask import current_app
from werkzeug.utils import secure_filename

try:
    from PIL import Image
except ImportError:  # Pillow is a hard requirement in requirements.txt; guarded for partial installs
    Image = None


def build_unique_filename(device_uid: str, original_name: str) -> str:
    ext = "jpg"
    if original_name and "." in original_name:
        ext = secure_filename(original_name).rsplit(".", 1)[-1].lower()
    ts = datetime.now(timezone.utc).strftime("%Y%m%d_%H%M%S%f")
    return f"{secure_filename(device_uid)}_{ts}_{uuid.uuid4().hex[:8]}.{ext}"


def save_detection_image(file_storage, device_uid: str) -> dict:
    """Persists an uploaded image and returns filename/path/size/dimensions."""
    upload_folder = current_app.config["UPLOAD_FOLDER"]
    os.makedirs(upload_folder, exist_ok=True)

    filename = build_unique_filename(device_uid, file_storage.filename)
    absolute_path = os.path.join(upload_folder, filename)
    file_storage.save(absolute_path)

    width = height = None
    if Image is not None:
        try:
            with Image.open(absolute_path) as img:
                width, height = img.size
        except Exception:
            pass

    return {
        "filename": filename,
        "local_path": absolute_path,
        "file_size_bytes": os.path.getsize(absolute_path),
        "width": width,
        "height": height,
    }


def delete_image_file(filename: str) -> None:
    upload_folder = current_app.config["UPLOAD_FOLDER"]
    path = os.path.join(upload_folder, secure_filename(filename))
    if os.path.exists(path):
        os.remove(path)
