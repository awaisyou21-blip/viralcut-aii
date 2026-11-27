# Deploy ViralCut AI as a real website (free) — Hugging Face Spaces

This puts the ViralCut AI backend on the internet as a website you can
open from your phone or laptop. You paste a YouTube link in the website,
and the server (not your phone) downloads the video, transcribes it with
Whisper, finds the viral moments, and renders 9:16 clips you can download.

Chosen host: **Hugging Face Spaces, Docker SDK, free CPU hardware**
(2 vCPU, 16 GB RAM, 50 GB disk). It is the only free host big enough
for this app: torch + Whisper need well over 1 GB of RAM. Render's free
tier (512 MB RAM, 0.1 CPU, sleeps after 15 minutes idle) is far too
small — the app would be killed for running out of memory before it
ever finished one clip.

## What you still need to do (nothing is created yet)

### 1. Create a free Hugging Face account
1. Go to https://huggingface.co and click **Sign Up** (free, email only,
   no card needed).
2. Confirm your email.

### 2. Create a Space
1. Go to https://huggingface.co/new-space (or Spaces → **Create new Space**).
2. Give it a name, e.g. `viralcut-ai`.
3. **Space SDK: Docker** → **Blank**. (Not Gradio, not Streamlit.)
4. **Space hardware: CPU Basic (Free)** — 2 vCPU / 16 GB RAM.
5. **Visibility: Private** is fine if you only want it for yourself.
   Free Spaces are often public-only; if Private is not offered, use
   Public — anyone with the link can open the site, but only you will
   know the link unless you share it.
6. Click **Create Space**. Hugging Face creates a new git repository
   for the Space and puts its own `README.md` in it (with the
   `sdk: docker` setting). **Do not delete or replace that README.md**
   — it is what tells Hugging Face this is a Docker Space.

### 3. Push these files into the Space
The files in this folder (`Dockerfile`, `.dockerignore`, `DEPLOY.md`,
plus the whole app: `backend/`, `frontend/`, `requirements.txt`,
`run_app.py`, etc.) need to go into the Space's git repository.
On a computer with git installed:

```bash
git clone https://huggingface.co/spaces/<your-username>/viralcut-ai
cd viralcut-ai
# copy all files from this folder into the cloned folder,
# EXCEPT the Space's own README.md — keep Hugging Face's version.
git add -A
git commit -m "Deploy ViralCut AI backend"
git push
```

If you do not have a computer with git, use the Space's web page:
open the Space → **Files** → **Add file** → **Upload files**, and
upload the files from this folder in small batches (keep the Space's
own `README.md` untouched).

> Do NOT push the `hero.png` file — it is a binary image the upload
> tool cannot carry. It is unused by the app (nothing references it),
> so leaving it out changes nothing.

### 4. Wait for the build, then open the site
- Hugging Face builds the Docker image after the push. The **first
  build takes a long time** (torch, Whisper, OpenCV and FFmpeg are
  large — expect 15–30 minutes). The Space page shows the build logs;
  wait until it says the Space is **Running**.
- Then open the Space URL: `https://huggingface.co/spaces/<your-username>/viralcut-ai`
  (or the `*.hf.space` link shown on the page). That is your website.
- Open it on your phone, paste a YouTube link, and the server does
  the clipping work.

## How the website works (for reference)
- Start command inside the container:
  `uvicorn backend.main:app --host 0.0.0.0 --port 7860 --workers 1`
  (Hugging Face routes traffic to port **7860**; the desktop
  `run_app.py` uses port 8000 on `127.0.0.1`, which only works on
  your own computer.)
- The pre-built React frontend in `frontend/dist/` is served by the
  backend itself at `/`, so there is no separate frontend server.
- API routes: `POST /api/jobs/youtube` (paste a link),
  `POST /api/jobs/upload` (upload a video file), `GET /api/jobs`,
  `GET /api/jobs/{id}`, `GET /api/clips/{id}/download`,
  `GET /api/system/status`, WebSocket `/ws` for live progress.
- Data (downloads, clips, the SQLite database) lives in `data/` inside
  the container and is **not permanent** — it is lost when the Space
  restarts. Download your clips before closing the site.

## Honest limits — please read before you start
1. **First build is slow.** torch + Whisper + OpenCV are several
   gigabytes to download and install. 15–30 minutes is normal.
2. **Free CPU is slow at Whisper.** Transcribing a long video on 2
   shared vCPUs takes minutes, not seconds. Short videos (a few
   minutes) work best. The default Whisper model is `tiny` (fast);
   `base` is more accurate but slower.
3. **The Space sleeps when idle.** After ~48 hours with no visitors
   it goes to sleep; the first visit after that takes a minute or two
   to wake up.
4. **YouTube downloads can fail.** YouTube sometimes blocks the IP
   addresses of big hosting providers, so `yt-dlp` may refuse a video
   that downloads fine at home. If a link fails, try a different video
   or upload the video file directly (`/api/jobs/upload`).
5. **One job at a time is safest.** Free CPU + 16 GB RAM handles one
   clip job well; several long videos at once can run out of memory.
6. **No GPU on the free tier.** Everything runs on CPU, so rendering
   is slower than on a computer with a graphics card.
