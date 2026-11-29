#!/usr/bin/env bash
# ViralCut AI — Codespaces environment setup (idempotent).
# Runs automatically on Codespace creation (postCreateCommand) and on
# every start (postStartCommand). Safe to run again by hand.
# Installs: ffmpeg (apt), CPU-only torch (PyTorch CPU wheel index),
# and the rest of requirements.txt minus the Windows-only `comtypes`
# and the torch line (already installed CPU-only above).
# Nothing is started here — start the app with ./codespaces-start.sh.
set -e
cd "$(dirname "$0")/.."

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "Installing ffmpeg..."
  sudo apt-get update
  sudo apt-get install -y --no-install-recommends ffmpeg
  sudo rm -rf /var/lib/apt/lists/*
else
  echo "ffmpeg already installed: $(command -v ffmpeg)"
fi

# Caption fonts (REQUIRED for burned-in captions): libass silently draws
# nothing when the .ass font is not installed, so without these the clips
# come out caption-less (verified 2026-11-29). DejaVu Sans is the font
# backend/caption_generator.py requests.
if ! fc-list 2>/dev/null | grep -qi "dejavu sans"; then
  echo "Installing caption fonts..."
  sudo apt-get update
  sudo apt-get install -y --no-install-recommends fonts-dejavu-core fonts-liberation fontconfig
  sudo rm -rf /var/lib/apt/lists/*
else
  echo "Caption fonts already installed."
fi

if ! python3 -c "import torch" >/dev/null 2>&1; then
  echo "Installing CPU-only torch (this is the slow step, a few minutes)..."
  # Build deps (e.g. flit_core) live on PyPI, NOT on the PyTorch CPU
  # index, so install them from PyPI first — otherwise pip fails with
  # "No matching distribution found for flit_core" when it only looks
  # at the PyTorch index below.
  pip install --no-cache-dir "flit_core<4,>=3.11"
  # --no-build-isolation: pip builds torch's deps (e.g. jinja2) using
  # the already-installed flit_core above, instead of creating an
  # isolated build env that re-downloads flit_core from the PyTorch
  # CPU index only — flit_core is not on that index, so the isolated
  # build fails with "No matching distribution found for flit_core".
  pip install --no-cache-dir --no-build-isolation --index-url https://download.pytorch.org/whl/cpu "torch>=2.1.0"
else
  echo "torch already installed."
fi

# Same filtering as the Dockerfile: skip torch (done above) and
# comtypes (Windows-only, never imported by the backend).
grep -v -e '^torch' -e '^comtypes' requirements.txt > /tmp/requirements-linux.txt
pip install --no-cache-dir -r /tmp/requirements-linux.txt

mkdir -p data/downloads data/audio data/clips data/subtitles data/cache

echo "Setup done. Start the app with: ./codespaces-start.sh"
