# ViralCut AI — Dockerfile for Hugging Face Spaces (Docker SDK)
# Deploys the FastAPI backend (backend/main.py) + the pre-built React
# frontend (frontend/dist/, served by the backend at "/").
#
# IMPORTANT: do NOT build this image with `docker build` on a machine and
# expect it to run on a phone. The image is built by Hugging Face when you
# push these files to a Space. See DEPLOY.md for the steps.
#
# Why this base image:
#   - python:3.10-slim matches the app's Python 3.10+ requirement and
#     keeps the image small. torch + Whisper are installed from PyPI.
#   - FFmpeg is installed from apt because the backend calls the `ffmpeg`
#     / `ffprobe` binaries (backend/config.py looks them up with shutil.which).

FROM python:3.10-slim

# System packages: FFmpeg (video render / audio extract) and git (only
# needed if the app itself shells out to git; kept minimal otherwise).
# fonts-dejavu-core + fonts-liberation: REQUIRED for burned-in captions.
# libass silently draws nothing when the .ass font is not installed, so
# without these the clips come out caption-less (verified 2026-11-29).
RUN apt-get update && apt-get install -y --no-install-recommends \
    ffmpeg \
    fonts-dejavu-core \
    fonts-liberation \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Install Python dependencies.
# Two lines of requirements.txt are handled specially (deployment-only
# change, no app code is modified):
#   - `torch` is installed CPU-only from the PyTorch CPU wheel index.
#     The default PyPI torch wheel bundles CUDA (~2.5 GB) and is
#     unnecessary on free CPU hardware.
#   - `comtypes` is a Windows-only package that the backend never
#     imports (verified: no `import comtypes` anywhere in backend/).
#     It is skipped so the Linux image build cannot fail on it.
COPY requirements.txt .
# flit_core (a torch build dependency) lives on PyPI, not on the
# PyTorch CPU index — install it from PyPI first, or the torch step
# below fails with "No matching distribution found for flit_core".
RUN pip install --no-cache-dir "flit_core<4,>=3.11" \
    && pip install --no-cache-dir --no-build-isolation --index-url https://download.pytorch.org/whl/cpu torch>=2.1.0 \
    && grep -v -e '^torch' -e '^comtypes' requirements.txt > requirements-linux.txt \
    && pip install --no-cache-dir -r requirements-linux.txt

# Copy the application. frontend/dist/ is pre-built and is served by
# the backend itself (backend/main.py mounts it at "/"), so no Node.js
# build step is needed in the image.
COPY . .

# Hugging Face Spaces routes public traffic to port 7860. The server
# must listen on 0.0.0.0 (not 127.0.0.1) or the Space is unreachable.
# One worker only: Whisper + torch already use most of the free CPU.
ENV PORT=7860
EXPOSE 7860

CMD ["sh", "-c", "uvicorn backend.main:app --host 0.0.0.0 --port ${PORT:-7860} --workers 1"]
