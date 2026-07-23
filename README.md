# AI-Based Smart Monkey Detection and Repellent System for Smart Agriculture

An enterprise-grade, full-stack BEIT final year major project: a Raspberry Pi
runs an ONNX object-detection model against a live camera feed, sounds a
physical alarm the instant a monkey is detected, and reports every detection
to a Flask REST API backed by PostgreSQL. A Flutter mobile app (Material 3,
clean architecture) gives farmers and administrators a real-time dashboard,
history, analytics, and multi-channel alerts (push, SMS, Telegram).

## Architecture

```
Camera → Raspberry Pi 4 (ONNX + OpenCV) → confidence ≥ threshold?
      → Save image + start alarm (PAM8403 / Bluetooth speaker)
      → Flask REST API (PostgreSQL)
          → SMS (Sparrow SMS / Twilio)
          → Telegram Bot
          → Push notification
          → Cloud backup (S3 / Firebase)
      → Flutter App: Dashboard ⇄ History ⇄ Analytics ⇄ Settings
```

## Repository layout

| Path         | What it is                                                            |
|--------------|------------------------------------------------------------------------|
| `backend/`   | Flask REST API, PostgreSQL models, auth (JWT/RBAC), SMS/Telegram/backup/report services |
| `database/`  | Canonical PostgreSQL DDL (`schema.sql`) + seed data                   |
| `ai_pi/`     | Raspberry Pi client: ONNX detector, alarm controller, API client, systemd service |
| `mobile/`    | Flutter app (Material 3, Provider, repository pattern, offline SQLite cache) |
| `docs/`      | Full deployment instructions                                          |

## The critical bug this project fixes

Earlier versions of this app always displayed the **first** detected image
instead of the newest one. This is fixed end-to-end:

- **Backend**: every uploaded image gets a globally-unique filename
  (`detection_images.filename UNIQUE`) and is served with a cache-busting
  `?v=<timestamp>` query parameter (`backend/app/models/detection.py`,
  `backend/app/api/detections.py`).
- **Flutter**: `DetectionProvider` polls `/detections/latest` every 2s
  (configurable) and only treats a result as "new" when its `id` differs
  from the last-processed id persisted in SharedPreferences — only then does
  it download the image, replace the dashboard, prepend to history, and fire
  alerts. History is written through a SQLite table keyed by detection id,
  so nothing is ever duplicated (`mobile/lib/providers/detection_provider.dart`,
  `mobile/lib/services/image_storage_service.dart`,
  `mobile/lib/services/database_service.dart`).

## Quick start

See **[docs/DEPLOYMENT.md](docs/DEPLOYMENT.md)** for full setup instructions
covering PostgreSQL, the Flask backend, the Raspberry Pi client, and building
the Flutter app in Android Studio.

```bash
# 1. Database
createdb monkey_detection_db
psql monkey_detection_db -f database/schema.sql

# 2. Backend
cd backend && python3 -m venv venv && source venv/bin/activate
pip install -r requirements.txt
cp .env.example .env   # edit DATABASE_URL etc.
flask --app run.py seed
python run.py

# 3. Raspberry Pi (on the Pi itself)
cd ai_pi && ./install.sh

# 4. Mobile app
cd mobile && flutter pub get && flutter run
```

## Tech stack

- **Backend**: Python, Flask, SQLAlchemy, Flask-JWT-Extended, PostgreSQL, ONNX Runtime, OpenCV
- **Mobile**: Flutter 3, Material 3, Provider, sqflite, cached_network_image, fl_chart
- **AI/Edge**: ONNX Runtime on Raspberry Pi 4, OpenCV, ALSA (`aplay`/`amixer`) for alarm playback
- **Integrations**: Sparrow SMS / Twilio, Telegram Bot API, AWS S3 / Firebase Storage, FCM push
