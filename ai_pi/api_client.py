"""Thin HTTP client for the Raspberry Pi -> Flask backend integration."""
import logging
import socket
import requests

logger = logging.getLogger("monkey_detector.api_client")


class ApiClient:
    def __init__(self, base_url: str, api_key: str, timeout: int = 10):
        self.base_url = base_url.rstrip("/")
        self.api_key = api_key
        self.timeout = timeout
        self.session = requests.Session()
        self.session.headers.update({"X-Device-Api-Key": api_key})

    def _local_ip(self) -> str:
        try:
            s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            s.connect(("8.8.8.8", 80))
            ip = s.getsockname()[0]
            s.close()
            return ip
        except Exception:
            return "127.0.0.1"

    def heartbeat(self) -> dict | None:
        """Reports liveness and pulls back the latest server-side device config
        (confidence threshold, alarm timeout, alarm source) so an admin can
        change these from the Flutter app without touching the Pi."""
        try:
            resp = self.session.post(
                f"{self.base_url}/api/v1/devices/heartbeat",
                json={"ip_address": self._local_ip()}, timeout=self.timeout,
            )
            resp.raise_for_status()
            return resp.json().get("data")
        except requests.RequestException:
            logger.warning("Heartbeat failed — backend unreachable", exc_info=True)
            return None

    def upload_detection(self, image_bytes: bytes, confidence: float, object_name: str = "monkey") -> dict | None:
        try:
            files = {"image": ("detection.jpg", image_bytes, "image/jpeg")}
            data = {"confidence": str(confidence), "object_name": object_name}
            resp = self.session.post(f"{self.base_url}/api/v1/detections", files=files, data=data, timeout=self.timeout)
            if resp.status_code >= 400:
                logger.error("Detection upload rejected (%s): %s", resp.status_code, resp.text)
                return None
            return resp.json().get("data", {}).get("detection")
        except requests.RequestException:
            logger.warning("Detection upload failed — will retry on next sighting", exc_info=True)
            return None

    def close_detection(self, detection_public_id: str) -> bool:
        try:
            resp = self.session.post(
                f"{self.base_url}/api/v1/detections/{detection_public_id}/close", timeout=self.timeout
            )
            return resp.status_code == 200
        except requests.RequestException:
            logger.warning("Closing detection %s failed", detection_public_id, exc_info=True)
            return False
