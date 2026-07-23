"""SMS delivery service. Supports Sparrow SMS (Nepal) and Twilio as pluggable providers.

Enable/disable and choose provider via Settings (sms_enabled / sms_provider) or
the .env defaults. Every send attempt is written to SMSLog regardless of outcome.
"""
import requests
from flask import current_app


class SMSService:
    def _is_enabled(self) -> bool:
        from app.models.settings import Setting
        setting = Setting.query.filter_by(farmer_id=None, key="sms_enabled").first()
        if setting is not None:
            return setting.value.strip().lower() == "true"
        return current_app.config.get("SMS_ENABLED", False)

    def _provider(self) -> str:
        from app.models.settings import Setting
        setting = Setting.query.filter_by(farmer_id=None, key="sms_provider").first()
        return (setting.value if setting else current_app.config.get("SMS_PROVIDER", "sparrow")).lower()

    def send(self, phone_number: str, message: str, detection_id: int = None, farmer_id: int = None) -> bool:
        from app.extensions import db
        from app.models.logs import SMSLog

        log = SMSLog(detection_id=detection_id, farmer_id=farmer_id, phone_number=phone_number,
                     message=message, provider=self._provider(), status="pending")
        db.session.add(log)
        db.session.flush()

        if not self._is_enabled():
            log.status = "disabled"
            log.provider_response = "SMS notifications are disabled in system settings"
            db.session.commit()
            return False

        try:
            if self._provider() == "twilio":
                ok, response = self._send_twilio(phone_number, message)
            else:
                ok, response = self._send_sparrow(phone_number, message)
            log.status = "sent" if ok else "failed"
            log.provider_response = str(response)[:2000]
        except Exception as exc:  # network/provider failure must never crash the request
            log.status = "failed"
            log.provider_response = str(exc)[:2000]
            ok = False
        db.session.commit()
        return ok

    def _send_sparrow(self, phone_number: str, message: str):
        token = current_app.config.get("SPARROW_SMS_TOKEN")
        if not token:
            return False, "SPARROW_SMS_TOKEN not configured"
        resp = requests.post(
            "https://sms.sparrowsms.com/v2/sms/",
            data={
                "token": token,
                "from": current_app.config.get("SPARROW_SMS_FROM", "MonkeyAI"),
                "to": phone_number.lstrip("+").replace("977", "", 1) if phone_number.startswith("+977") else phone_number,
                "text": message,
            },
            timeout=10,
        )
        return resp.ok, resp.text

    def _send_twilio(self, phone_number: str, message: str):
        sid = current_app.config.get("TWILIO_ACCOUNT_SID")
        token = current_app.config.get("TWILIO_AUTH_TOKEN")
        from_number = current_app.config.get("TWILIO_FROM_NUMBER")
        if not (sid and token and from_number):
            return False, "Twilio credentials not configured"
        resp = requests.post(
            f"https://api.twilio.com/2010-04-01/Accounts/{sid}/Messages.json",
            data={"From": from_number, "To": phone_number, "Body": message},
            auth=(sid, token),
            timeout=10,
        )
        return resp.status_code in (200, 201), resp.text

    def send_detection_alert(self, detection) -> None:
        farmer = detection.farmer
        if not farmer or farmer.status != "approved":
            return
        numbers = [p.phone_number for p in farmer.phone_numbers if p.is_active]
        if farmer.user and farmer.user.phone_number:
            numbers.append(farmer.user.phone_number)
        message = (
            "WARNING! Monkey detected in your farm.\n"
            f"Time: {detection.detection_time.strftime('%I:%M %p')}\n"
            f"Confidence: {round(detection.confidence * 100)}%\n"
            "Please check immediately."
        )
        sent_any = False
        for number in set(numbers):
            if self.send(number, message, detection_id=detection.id, farmer_id=farmer.id):
                sent_any = True
        detection.sms_status = "sent" if sent_any else ("disabled" if not self._is_enabled() else "failed")


sms_service = SMSService()
