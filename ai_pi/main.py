"""Raspberry Pi main loop: Camera -> ONNX detection -> Alarm -> Flask API.

State machine (matches the required alarm behaviour exactly):
    IDLE --(monkey seen, confidence >= threshold)--> ACTIVE
        on transition IDLE -> ACTIVE: start alarm, upload ONE detection event
        while ACTIVE and monkey keeps being seen: alarm keeps looping, no re-upload
    ACTIVE --(monkey unseen for `alarm_disappear_timeout_sec` seconds)--> IDLE
        on transition ACTIVE -> IDLE: stop alarm, close out the detection (duration)

This guarantees exactly one Detection/history row per continuous sighting
(never one per frame), which is what "Never duplicate history" requires
upstream in the Flutter app and database.
"""
import logging
import signal
import sys
import threading
import time

import cv2

from config import PiConfig
from detector import OnnxMonkeyDetector
from alarm_controller import AlarmController
from api_client import ApiClient

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
    handlers=[logging.StreamHandler(sys.stdout), logging.FileHandler("monkey_detector.log")],
)
logger = logging.getLogger("monkey_detector.main")


class DeviceRuntimeConfig:
    """Server-adjustable settings, refreshed on every heartbeat so an admin can
    change threshold/timeout/alarm-source from the Flutter app without SSH."""

    def __init__(self, cfg: PiConfig):
        self.confidence_threshold = cfg.CONFIDENCE_THRESHOLD
        self.alarm_disappear_timeout_sec = cfg.ALARM_DISAPPEAR_TIMEOUT_SEC
        self.alarm_source = cfg.ALARM_SOURCE
        self.alarm_volume = cfg.ALARM_VOLUME
        self._lock = threading.Lock()

    def update_from_heartbeat(self, data: dict):
        if not data:
            return
        with self._lock:
            self.confidence_threshold = float(data.get("confidence_threshold", self.confidence_threshold))
            self.alarm_disappear_timeout_sec = float(
                data.get("alarm_disappear_timeout_sec", self.alarm_disappear_timeout_sec)
            )
            self.alarm_source = data.get("alarm_source", self.alarm_source)
            self.alarm_volume = int(data.get("alarm_volume", self.alarm_volume))


def heartbeat_worker(api: ApiClient, runtime_cfg: DeviceRuntimeConfig, interval: int, stop_event: threading.Event):
    while not stop_event.is_set():
        data = api.heartbeat()
        runtime_cfg.update_from_heartbeat(data)
        stop_event.wait(interval)


def main():
    cfg = PiConfig
    if not cfg.DEVICE_API_KEY or not cfg.DEVICE_UID:
        logger.error("DEVICE_API_KEY / DEVICE_UID are not set — register this device from the "
                     "Admin dashboard first and copy them into ai_pi/.env")
        sys.exit(1)

    detector = OnnxMonkeyDetector(
        model_path=cfg.MODEL_PATH, input_size=cfg.MODEL_INPUT_SIZE, class_names=cfg.CLASS_NAMES,
        conf_threshold=cfg.CONFIDENCE_THRESHOLD, iou_threshold=cfg.NMS_IOU_THRESHOLD,
    )
    api = ApiClient(cfg.API_BASE_URL, cfg.DEVICE_API_KEY)
    runtime_cfg = DeviceRuntimeConfig(cfg)
    alarm = AlarmController(cfg.ALARM_SOUND_PATH, runtime_cfg.alarm_source, cfg.BLUETOOTH_ALSA_DEVICE, runtime_cfg.alarm_volume)

    stop_event = threading.Event()
    threading.Thread(
        target=heartbeat_worker, args=(api, runtime_cfg, cfg.HEARTBEAT_INTERVAL_SEC, stop_event), daemon=True
    ).start()

    def handle_shutdown(signum, frame):
        logger.info("Shutdown signal received, stopping...")
        stop_event.set()

    signal.signal(signal.SIGINT, handle_shutdown)
    signal.signal(signal.SIGTERM, handle_shutdown)

    cap = cv2.VideoCapture(cfg.camera_source())
    cap.set(cv2.CAP_PROP_FRAME_WIDTH, cfg.FRAME_WIDTH)
    cap.set(cv2.CAP_PROP_FRAME_HEIGHT, cfg.FRAME_HEIGHT)
    if not cap.isOpened():
        logger.error("Could not open camera source %s", cfg.CAMERA_SOURCE)
        sys.exit(1)

    logger.info("Monkey detection started. Confidence threshold=%.2f, disappear timeout=%.1fs",
                runtime_cfg.confidence_threshold, runtime_cfg.alarm_disappear_timeout_sec)

    state = "IDLE"
    current_detection_id = None
    last_seen_at = 0.0
    frame_count = 0

    try:
        while not stop_event.is_set():
            ok, frame = cap.read()
            if not ok:
                logger.warning("Camera frame read failed, retrying...")
                time.sleep(0.5)
                continue

            frame_count += 1
            if frame_count % cfg.INFERENCE_EVERY_N_FRAMES != 0:
                continue

            alarm.source = runtime_cfg.alarm_source  # picks up admin-changed alarm source live
            detector.conf_threshold = runtime_cfg.confidence_threshold

            sighting = detector.detect_monkey(frame)
            now = time.time()

            if sighting is not None:
                last_seen_at = now
                if state == "IDLE":
                    logger.info("Monkey detected! confidence=%.2f", sighting.confidence)
                    alarm.start()
                    ok_encode, buf = cv2.imencode(".jpg", frame, [cv2.IMWRITE_JPEG_QUALITY, 90])
                    if ok_encode:
                        result = api.upload_detection(buf.tobytes(), sighting.confidence)
                        current_detection_id = result["id"] if result else None
                    state = "ACTIVE"
            else:
                if state == "ACTIVE" and (now - last_seen_at) >= runtime_cfg.alarm_disappear_timeout_sec:
                    logger.info("Monkey no longer visible for %.1fs, stopping alarm",
                                runtime_cfg.alarm_disappear_timeout_sec)
                    alarm.stop()
                    if current_detection_id:
                        api.close_detection(current_detection_id)
                    current_detection_id = None
                    state = "IDLE"
    finally:
        alarm.stop()
        cap.release()
        logger.info("Monkey detection stopped.")


if __name__ == "__main__":
    main()
