# How to run ViralCut AI (your own copy)

This is a full copy of **NextRise Clipper AI** — an AI short-form video
clipper. Paste a YouTube link or upload a long video (MP4, MOV, MKV, WEBM,
AVI, TS), and it finds the viral moments, cuts them into 9:16 vertical
clips (1080×1920) for TikTok / YouTube Shorts / Instagram Reels, adds
word-level captions, and lets you download the clips.

## What is inside

- `backend/` — FastAPI server: Whisper speech recognition, viral-moment
  discovery (7-pass scoring), smart reframing (face tracking to 9:16),
  caption generator (word-by-word karaoke captions), video renderer
  (FFmpeg), job engine, database.
- `frontend/` — React 19 + TypeScript + Vite studio UI (dark theme, live
  progress, clip grid, score breakdowns). A pre-built `frontend/dist/`
  is included, so the backend can serve the UI directly.
- `data/` — empty folders for audio, cache, clips, downloads, subtitles.
- `run_app.py` — starts the server on http://127.0.0.1:8000 and opens
  your browser.

## Run on Windows (the easy way)

1. Make sure **Python 3.10+** is installed (setup.bat can install it via
   winget if it is missing).
2. Double-click **`setup.bat`** once. It checks Python and FFmpeg, creates
   a `.venv` environment, installs the dependencies from
   `requirements.txt` (FastAPI, Whisper, PyTorch, OpenCV, yt-dlp, …) and
   puts a "NextRise Clipper AI" shortcut on the Desktop. This first
   install takes a while — the AI models (Whisper, PyTorch) are large.
3. Double-click **`start.bat`** (or the Desktop shortcut). Your browser
   opens at **http://127.0.0.1:8000**.
4. Paste a video link or upload a file, wait for the analysis, then
   preview and download the clips.

## Run manually (if the .bat files do not work)

```bat
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
python run_app.py
```

Then open http://127.0.0.1:8000 in your browser. Keep the black window
open while you use the app; press Ctrl+C to stop it.

## Rebuilding the frontend (only if you change the UI code)

```bat
cd frontend
npm install
npm run build
```

## What you need

- Windows 10/11, Python 3.10+, FFmpeg (setup.bat installs it if missing).
- Internet, for downloading the Whisper model on first run and for
  YouTube links.
- A fair amount of disk space and RAM — Whisper + PyTorch are heavy.
  A GPU (NVIDIA, NVENC) makes rendering faster, but CPU works too.

## Credit

Based on NextRise Clipper AI by NextRise Digital
(https://github.com/sajidalikhan033586-dot/viralcut-ai), Apache License
2.0 — see `LICENSE`. The original README is kept in this folder.
