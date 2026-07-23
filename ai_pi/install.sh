#!/usr/bin/env bash
# Sets up the Raspberry Pi client: system packages, Python venv, systemd service.
set -euo pipefail

cd "$(dirname "$0")"

echo "== Installing system packages (camera, audio, bluetooth) =="
sudo apt-get update
sudo apt-get install -y python3-venv python3-pip alsa-utils bluez bluez-tools bluealsa \
    libatlas-base-dev libopenjp2-7 libtiff6 ffmpeg

echo "== Creating Python virtual environment =="
python3 -m venv venv
source venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt

if [ ! -f .env ]; then
  cp .env.example .env
  echo ">> Created ai_pi/.env — edit it with your API_BASE_URL, DEVICE_API_KEY and DEVICE_UID"
fi

mkdir -p models sounds
if [ ! -f models/monkey_detector.onnx ]; then
  echo ">> Place your trained monkey_detector.onnx file in ai_pi/models/"
fi
if [ ! -f sounds/alarm.wav ]; then
  echo ">> Place your alarm .wav file in ai_pi/sounds/alarm.wav"
fi

echo "== Installing systemd service (auto-start on boot) =="
sudo cp monkey-detector.service /etc/systemd/system/monkey-detector.service
sudo systemctl daemon-reload
sudo systemctl enable monkey-detector.service

echo "Setup complete. Start with: sudo systemctl start monkey-detector"
echo "View logs with:            journalctl -u monkey-detector -f"
