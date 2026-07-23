"""Drives the physical alarm: continuous looped playback through the PAM8403
amplifier (wired 3.5mm/I2S ALSA output) and/or a paired Bluetooth speaker
(via the `bluealsa` ALSA plugin), or triggers the mobile app's alarm instead.

Uses `aplay`/`amixer` (ALSA command-line tools, preinstalled on Raspberry Pi OS)
in a background thread so playback survives independently of the detection
loop and can be started/stopped instantly without blocking frame capture.
"""
import logging
import subprocess
import threading
import time

logger = logging.getLogger("monkey_detector.alarm")

SOURCE_PI = "raspberry_pi_speaker"
SOURCE_BLUETOOTH = "bluetooth_speaker"
SOURCE_MOBILE = "mobile_alarm"
SOURCE_BOTH = "both"


class AlarmController:
    def __init__(self, sound_path: str, source: str, bluetooth_alsa_device: str, volume: int = 80):
        self.sound_path = sound_path
        self.source = source
        self.bluetooth_alsa_device = bluetooth_alsa_device
        self.volume = volume

        self._thread: threading.Thread | None = None
        self._stop_event = threading.Event()
        self._active = False

    @property
    def is_active(self) -> bool:
        return self._active

    def _alsa_devices(self) -> list[str]:
        if self.source == SOURCE_PI:
            return ["default"]
        if self.source == SOURCE_BLUETOOTH:
            return [self.bluetooth_alsa_device]
        if self.source == SOURCE_BOTH:
            return ["default", self.bluetooth_alsa_device]
        return []  # mobile_alarm: no local playback, Flutter app handles it

    def _set_volume(self):
        try:
            subprocess.run(["amixer", "sset", "PCM", f"{self.volume}%"], check=False,
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=3)
        except Exception:
            logger.debug("amixer volume set failed (non-fatal)", exc_info=True)

    def _loop(self):
        self._set_volume()
        devices = self._alsa_devices()
        while not self._stop_event.is_set():
            if not devices:
                # mobile-only alarm: nothing to play locally, just idle until stopped
                time.sleep(0.2)
                continue
            for device in devices:
                if self._stop_event.is_set():
                    break
                try:
                    subprocess.run(["aplay", "-D", device, self.sound_path],
                                    check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=15)
                except FileNotFoundError:
                    logger.error("`aplay` not found — install alsa-utils on the Raspberry Pi")
                    time.sleep(1)
                except Exception:
                    logger.exception("Alarm playback failed on device %s", device)
                    time.sleep(0.5)

    def start(self):
        """Idempotent: calling start() while already active is a no-op, so the
        alarm keeps looping continuously without gaps while the monkey stays visible."""
        if self._active:
            return
        logger.info("ALARM STARTED (source=%s)", self.source)
        self._active = True
        self._stop_event.clear()
        self._thread = threading.Thread(target=self._loop, daemon=True)
        self._thread.start()

    def stop(self):
        if not self._active:
            return
        logger.info("ALARM STOPPED")
        self._stop_event.set()
        if self._thread:
            self._thread.join(timeout=2)
        self._active = False
