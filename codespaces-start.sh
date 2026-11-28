#!/usr/bin/env bash
# ViralCut AI — start the app inside a GitHub Codespace.
# One command: ./codespaces-start.sh
# Serves the FastAPI backend (backend/main.py) + the pre-built React
# frontend (frontend/dist/, served by the backend at "/") on port 7860.
set -e
cd "$(dirname "$0")"

if ! python3 -c "import uvicorn" >/dev/null 2>&1; then
  echo "Dependencies are not installed yet — running setup first..."
  bash .devcontainer/setup.sh
fi

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "ffmpeg is missing — running setup first..."
  bash .devcontainer/setup.sh
fi

PORT="${PORT:-7860}"
echo "Starting ViralCut AI on http://0.0.0.0:${PORT} ..."
echo "In the Codespaces Ports panel, set port ${PORT} to Public, then open the forwarded URL."
exec uvicorn backend.main:app --host 0.0.0.0 --port "${PORT}" --workers 1
