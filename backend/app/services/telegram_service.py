"""Telegram Bot integration — sends detection photo + caption to subscribed users/groups."""
import requests
from flask import current_app


class TelegramService:
    def _is_enabled(self) -> bool:
        from app.models.settings import Setting
        setting = Setting.query.filter_by(farmer_id=None, key="telegram_enabled").first()
        if setting is not None:
            return setting.value.strip().lower() == "true"
        return current_app.config.get("TELEGRAM_ENABLED", False)

    def _bot_token(self) -> str:
        return current_app.config.get("TELEGRAM_BOT_TOKEN", "")

    def _send_photo(self, chat_id: str, photo_path: str, caption: str):
        token = self._bot_token()
        url = f"https://api.telegram.org/bot{token}/sendPhoto"
        with open(photo_path, "rb") as photo:
            resp = requests.post(
                url, data={"chat_id": chat_id, "caption": caption, "parse_mode": "HTML"},
                files={"photo": photo}, timeout=15,
            )
        return resp.ok, resp.text

    def send_detection_alert(self, detection) -> None:
        from app.extensions import db
        from app.models.logs import TelegramLog

        farmer = detection.farmer
        if not farmer or farmer.status != "approved":
            return

        image = detection.primary_image
        caption = (
            f"🐒 <b>Monkey Detected!</b>\n"
            f"Farm: {farmer.farm_name}\n"
            f"Device: {detection.device.name if detection.device else '-'}\n"
            f"Confidence: {round(detection.confidence * 100)}%\n"
            f"Time: {detection.detection_time.strftime('%I:%M %p')} on {detection.detection_date.isoformat()}"
        )

        subscribers = list(farmer.telegram_subscribers.filter_by(is_active=True))
        if not subscribers:
            detection.telegram_status = "disabled"
            return

        if not self._is_enabled() or not self._bot_token():
            detection.telegram_status = "disabled"
            for sub in subscribers:
                db.session.add(TelegramLog(detection_id=detection.id, farmer_id=farmer.id, chat_id=sub.chat_id,
                                            message=caption, status="disabled"))
            return

        sent_any = False
        for sub in subscribers:
            log = TelegramLog(detection_id=detection.id, farmer_id=farmer.id, chat_id=sub.chat_id,
                               message=caption, status="pending")
            db.session.add(log)
            try:
                if image and image.local_path:
                    ok, response = self._send_photo(sub.chat_id, image.local_path, caption)
                else:
                    ok, response = False, "No image available"
                log.status = "sent" if ok else "failed"
                log.provider_response = str(response)[:2000]
                sent_any = sent_any or ok
            except Exception as exc:
                log.status = "failed"
                log.provider_response = str(exc)[:2000]

        detection.telegram_status = "sent" if sent_any else "failed"


telegram_service = TelegramService()
