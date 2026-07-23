"""Raspberry Pi client configuration, loaded from ai_pi/.env."""
import os
from dotenv import load_dotenv

BASE_DIR = os.path.abspath(os.path.dirname(__file__))
load_dotenv(os.path.join(BASE_DIR, ".env"))


class PiConfig:
    API_BASE_URL = os.getenv("API_BASE_URL", "http://localhost:5000").rstrip("/")
    DEVICE_API_KEY = os.getenv("DEVICE_API_KEY", "")
    DEVICE_UID = os.getenv("DEVICE_UID", "")

    CAMERA_SOURCE = os.getenv("CAMERA_SOURCE", "0")
    FRAME_WIDTH = int(os.getenv("FRAME_WIDTH", 640))
    FRAME_HEIGHT = int(os.getenv("FRAME_HEIGHT", 480))
    INFERENCE_EVERY_N_FRAMES = int(os.getenv("INFERENCE_EVERY_N_FRAMES", 2))

    MODEL_PATH = os.path.join(BASE_DIR, os.getenv("MODEL_PATH", "models/monkey_detector.onnx"))
    MODEL_INPUT_SIZE = int(os.getenv("MODEL_INPUT_SIZE", 640))
    CLASS_NAMES = [c.strip() for c in os.getenv("CLASS_NAMES", "monkey").split(",")]
    CONFIDENCE_THRESHOLD = float(os.getenv("CONFIDENCE_THRESHOLD", 0.80))
    NMS_IOU_THRESHOLD = float(os.getenv("NMS_IOU_THRESHOLD", 0.45))

    ALARM_DISAPPEAR_TIMEOUT_SEC = float(os.getenv("ALARM_DISAPPEAR_TIMEOUT_SEC", 3))
    ALARM_SOUND_PATH = os.path.join(BASE_DIR, os.getenv("ALARM_SOUND_PATH", "sounds/alarm.wav"))
    ALARM_SOURCE = os.getenv("ALARM_SOURCE", "raspberry_pi_speaker")
    BLUETOOTH_ALSA_DEVICE = os.getenv("BLUETOOTH_ALSA_DEVICE", "bluealsa")
    ALARM_VOLUME = int(os.getenv("ALARM_VOLUME", 80))

    HEARTBEAT_INTERVAL_SEC = int(os.getenv("HEARTBEAT_INTERVAL_SEC", 10))

    @classmethod
    def camera_source(cls):
        # Accept either a numeric webcam index or an RTSP/file path.
        return int(cls.CAMERA_SOURCE) if cls.CAMERA_SOURCE.isdigit() else cls.CAMERA_SOURCE
