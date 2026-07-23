# Deployment Guide

This guide walks through deploying every component: PostgreSQL, the Flask
backend, the Raspberry Pi AI client, and the Flutter mobile app.

---

## 1. PostgreSQL database

```bash
sudo -u postgres createuser monkey_user --pwprompt
sudo -u postgres createdb monkey_detection_db -O monkey_user
psql -U monkey_user -d monkey_detection_db -f database/schema.sql
```

`schema.sql` creates all required tables (users, roles, farmers, devices,
detections, detection_images, detection_history, notifications, sms_logs,
telegram_logs, alarm_logs, analytics_daily, settings, audit_logs, backups)
and seeds the three roles + default global settings.

> In normal development you don't need to run `schema.sql` by hand — the
> Flask backend uses SQLAlchemy models with the same shape and
> `flask --app run.py seed` seeds roles/settings/super-admin for you. Use
> `schema.sql` for direct DBA review or disaster-recovery restores.

---

## 2. Flask backend

```bash
cd backend
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```

Edit `.env`:

- `DATABASE_URL` — `postgresql://monkey_user:<password>@localhost:5432/monkey_detection_db`
- `SECRET_KEY` / `JWT_SECRET_KEY` — generate strong random values (`python -c "import secrets; print(secrets.token_hex(32))"`)
- `PUBLIC_BASE_URL` — the URL the Flutter app / Raspberry Pi will reach this server at (e.g. `http://192.168.1.50:5000`)
- SMS / Telegram / cloud backup credentials — optional, see sections below

Initialize the database and create the first Super Admin:

```bash
flask --app run.py seed
# creates roles, default settings, and a super admin.
# Override the default with env vars before running seed:
#   SEED_SUPERADMIN_USERNAME=admin SEED_SUPERADMIN_PASSWORD='Str0ng!Pass' flask --app run.py seed
```

Run the dev server:

```bash
python run.py          # http://0.0.0.0:5000
```

Production (Gunicorn behind Nginx/Caddy with HTTPS):

```bash
gunicorn -w 4 -b 0.0.0.0:5000 'app:create_app()'
```

### SMS (Sparrow SMS — Nepal)

1. Register at https://sms.sparrowsms.com and obtain a token.
2. Set `SMS_ENABLED=true`, `SPARROW_SMS_TOKEN=...` in `.env` (or toggle via
   `PUT /api/v1/settings` as Super Admin from the app).
3. Twilio is available as a fallback provider (`SMS_PROVIDER=twilio`).

### Telegram Bot

1. Create a bot with [@BotFather](https://t.me/BotFather), copy the token into
   `TELEGRAM_BOT_TOKEN`, set `TELEGRAM_ENABLED=true`.
2. Each farmer adds their chat id via `POST /api/v1/farmers/me/telegram`
   (get your chat id by messaging [@userinfobot](https://t.me/userinfobot)).
   Groups work the same way — add the bot to the group and use the group's
   chat id.

### Cloud backup (S3 or Firebase)

- **S3**: set `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_S3_BUCKET`, `AWS_REGION`.
- **Firebase Storage**: set `FIREBASE_CREDENTIALS_JSON` (path to a service
  account JSON) and `FIREBASE_STORAGE_BUCKET`.
- Enable with `BACKUP_ENABLED=true` and choose the provider with
  `BACKUP_PROVIDER=s3|firebase`. Trigger a manual backup with
  `POST /api/v1/backups/run` (Super Admin), or set up a cron job / systemd
  timer calling that endpoint on a schedule.

---

## 3. Raspberry Pi client

On the Raspberry Pi 4 (Raspberry Pi OS Bullseye/Bookworm):

```bash
git clone <this-repo>
cd Detection_of_Monkey/ai_pi
./install.sh
```

`install.sh` installs `alsa-utils`, `bluez`/`bluealsa` (for Bluetooth
speaker output), creates a Python venv, installs `requirements.txt`, and
registers a systemd service so detection starts automatically on boot.

1. **Register the device** from the app or via API as an Admin:
   `POST /api/v1/devices {"name": "Field Pi 1", "farmer_id": <id>}` — copy
   the returned `api_key` and the `device_uid`.
2. Edit `ai_pi/.env`: set `API_BASE_URL` (the Flask server's address),
   `DEVICE_API_KEY`, `DEVICE_UID`.
3. Place your trained model at `ai_pi/models/monkey_detector.onnx`
   (see `ai_pi/models/README.md` for the expected export format) and your
   alarm sound at `ai_pi/sounds/alarm.wav`.
4. Wire the **PAM8403** amplifier to the Pi's 3.5mm/I2S audio out and to a
   speaker; for a Bluetooth speaker, pair it first (`bluetoothctl`) so it's
   reachable as a `bluealsa` ALSA device.
5. Start the service:

```bash
sudo systemctl start monkey-detector
journalctl -u monkey-detector -f   # tail logs
```

The client heartbeats every 10s (configurable) and pulls the latest
confidence threshold / alarm timeout / alarm source set by the Admin in the
app, so those can be tuned remotely without touching the Pi.

---

## 4. Flutter mobile app (Android Studio / VS Code)

```bash
cd mobile
flutter pub get
flutter gen-l10n     # regenerates lib/l10n/generated/ from the ARB files (also runs automatically on build)
```

Open the `mobile/` folder in Android Studio (File → Open), let Gradle sync,
then Run. Or from the command line:

```bash
flutter run                       # debug, connected device/emulator
flutter build apk --release       # release APK
```

On first launch, go to **Settings → Server Settings** and enter the Flask
backend's IP/port (e.g. `http://192.168.1.50:5000`). Register a Farmer
account (or log in as the Admin created during `flask seed`), and once an
Admin approves the farmer, detections will start appearing on the dashboard
within one polling interval (2s default) of the Raspberry Pi reporting them.

### Required packages

Already declared in `mobile/pubspec.yaml`: `provider`, `http`,
`shared_preferences`, `cached_network_image`, `flutter_cache_manager`,
`path_provider`, `intl`, `flutter_local_notifications`, `audioplayers`,
`flutter_vibrate`, `fl_chart`, `permission_handler`, `flutter_secure_storage`,
plus `sqflite` (offline history cache) and `connectivity_plus` (offline
detection) needed for the offline-mode requirements.

---

## 5. Roles & first-run workflow

1. `flask --app run.py seed` creates the Super Admin.
2. Super Admin logs into the app → creates Admin accounts (`POST /api/v1/users/admins`)
   and/or approves self-registered Farmer accounts (Admin panel in the app,
   or `POST /api/v1/farmers/<id>/approve`).
3. Admin registers each farmer's Raspberry Pi device (`POST /api/v1/devices`).
4. Farmer logs in, sees their own farm's dashboard, history and analytics only.

---

## 6. Troubleshooting

| Symptom | Fix |
|---|---|
| App shows "Could not reach the server" | Check Settings → Server IP matches the Flask host's LAN IP, and both devices are on the same network / port 5000 is open. |
| Raspberry Pi shows offline in the app | Check `journalctl -u monkey-detector`, confirm `DEVICE_API_KEY`/`DEVICE_UID` in `ai_pi/.env`, and that the Pi can reach `API_BASE_URL`. |
| No alarm sound | Confirm `ai_pi/sounds/alarm.wav` exists, `aplay -l` lists your output device, and `alarm_source` for the device isn't set to `mobile_alarm` only. |
| SMS/Telegram not sending | Confirm `sms_enabled`/`telegram_enabled` are `true` in Settings (Super Admin), and provider credentials are set in `backend/.env`. |
