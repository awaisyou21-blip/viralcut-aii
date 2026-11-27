# Deploy ViralCut AI on Render — free, NO card required

This is the no-card fallback after Hugging Face Docker Spaces went
paid-only (Docker/Gradio need PRO) and Northflank asked for a card.
The code is already on GitHub at
**https://github.com/awaisyou21-blip/viralcut-aii** (branch `main`),
so Render can deploy straight from that repo.

## Card requirement — verified, no card needed

**No credit card is required for Render's Free tier.** Verified
2026-11-27 from Render's own docs:

- **render.com/docs/free** ("Deploy for Free", read 2026-11-27):
  creating a free web service is just "Sign up for Render", pick
  **New → Web Service**, choose compute plan **Free** — "That's it!"
  The page never asks for a card. It says that if you go over your
  included bandwidth or build minutes **without a payment method on
  file, Render suspends your free services instead of billing you**.
- Render's own article "Platforms with a real free tier for
  developers in 2026" (render.com): **"No credit card is required."**

So: sign up, deploy, pay nothing. The trade-off is not money, it is
RAM (see "Honest limits" below).

## What Render will run

- **Service:** Web Service, Docker runtime, from the repo above.
- **Start command** (already in the repo's `Dockerfile`):
  `uvicorn backend.main:app --host 0.0.0.0 --port ${PORT:-7860} --workers 1`
- **Frontend:** the pre-built React app in `frontend/dist/` is served
  by the backend itself at `/` — no separate frontend service.
- **Health check:** `GET /api/system/status` (verified: this route
  exists in `backend/main.py`).
- **URL after deploy:** `https://viralcut-ai.onrender.com`

## Exact steps (user / browser)

### 1. Create a free Render account

1. Go to **https://dashboard.render.com** and click **Sign Up**.
2. Sign up with Google using **awaisyou15@gmail.com** (the user's
   Google account). No card is asked for.
3. Confirm the email if Render sends one.

### 2. Connect the GitHub repo

1. In the Render Dashboard, click **New → Blueprint**
   (this reads `render.yaml` from the repo and creates the service
   exactly as defined there).
2. Connect GitHub if asked. Render will ask to install its GitHub App
   / authorize access to repositories. Authorize the account
   **awaisyou21-blip** and give access to the repo
   **awaisyou21-blip/viralcut-aii** (All repositories also works).
3. Select the repo **viralcut-aii**. Render reads `render.yaml` and
   shows the service it will create. Check these values:
   - Name: `viralcut-ai`
   - Runtime: **Docker**, Dockerfile path `./Dockerfile`
   - Branch: `main`
   - Plan: **Free**
   - Region: Oregon
   - Health check path: `/api/system/status`
   - Env var: `PORT=7860`
4. Click **Apply** / **Create**. Do NOT change the plan to a paid one.

*Manual alternative (if Blueprint is not offered):* **New → Web
Service → Build and deploy from a Git repository** → pick
`awaisyou21-blip/viralcut-aii`, branch `main`, Runtime **Docker**,
Dockerfile Path `./Dockerfile`, Instance Type **Free**, Region
Oregon, Health Check Path `/api/system/status`, Environment Variable
`PORT=7860`, then **Create Web Service**.

### 3. Wait for the build

- The first Docker build is long: CPU-only torch, Whisper, OpenCV
  and FFmpeg are large. Expect **15–30+ minutes** on the free
  builder. Watch the deploy logs in the Render Dashboard.
- Free workspaces get **500 build minutes/month**. One build of this
  app can use a large chunk of that — avoid repeated rebuilds.
- When the logs say the service is **Live**, open
  **https://viralcut-ai.onrender.com** on the phone or Chromebook.

### 4. Use it — tiny model, short videos only

1. Open the URL. If the service was idle for 15+ minutes, the first
   visit takes **about 1 minute** to wake up (Render shows a loading
   page meanwhile) — that is normal on the free plan.
2. Paste a YouTube link (or upload a file).
3. **In the model-size dropdown, pick `tiny`.** Do NOT pick `base`.
   The frontend defaults to `tiny` for both YouTube jobs
   (`frontend/src/components/VideoInput.tsx`, default `'tiny'`) and
   uploads (`frontend/src/App.tsx`, `settings.model_size || 'tiny'`),
   so leave it on tiny.
4. Use **short videos only** (a few minutes), **one job at a time**,
   and **download each clip as soon as it is ready** (see limits).

## Honest limits — read before you start

1. **512 MB RAM, 0.1 CPU.** The Free instance is 512 MB RAM with a
   fractional CPU (Render pricing, checked Nov 2026). This app was
   built for 2–4 GB. That is the whole gamble of this deploy.
2. **It will very likely start and serve the website, but a full clip
   job is a coin flip.** Python + FastAPI + importing torch already
   uses a few hundred MB; adding the Whisper `tiny` model, OpenCV and
   an FFmpeg render on top can push past 512 MB and get the container
   killed (OOM) mid-job. Short videos with `tiny` are the only
   realistic case. Long videos will almost certainly fail.
3. **The `base` model will not work here.** `base` needs ~1 GB of
   weights alone on top of torch. Note a trap in the code: the API
   defaults in `backend/main.py` are `model_size: "base"` for both
   `/api/jobs/youtube` and `/api/jobs/upload`, and the config value
   `whisper_model_size: "tiny"` in `backend/config.py` is never
   actually read by the job engine — the per-job `model_size` wins.
   So the frontend MUST send `tiny` (it does by default — see step 4
   above). A direct API call that omits `model_size` will try `base`
   and very likely OOM.
4. **Sleeps after 15 minutes idle.** No traffic for 15 minutes and
   Render spins the service down. Next visit takes ~1 minute to wake.
   The WebSocket (`/ws`) counts as traffic while a job page is open.
5. **750 free instance hours/month.** That covers exactly one service
   running around the clock. If the hours run out, Render suspends
   free services until next month.
6. **Everything in `data/` is lost on spin-down / restart /
   redeploy.** Free services have an ephemeral filesystem and no
   persistent disk: the SQLite database (`data/viralcut.db`),
   downloads, audio and rendered clips are wiped every time the
   service spins down, restarts, or redeploys. Download clips
   immediately; do not treat the site as storage.
7. **No shell/SSH on the free plan, and Render may restart a free
   service at any time.** Logs are kept for 7 days.
8. **YouTube downloads can fail.** YouTube sometimes blocks the IP
   addresses of big hosting providers, so `yt-dlp` may refuse a video
   that downloads fine at home. If a link fails, try a different
   video or upload the video file directly.
9. **Bandwidth/build overages suspend instead of billing** (no card
   on file), per render.com/docs/free — but that also means the site
   can go dark for the rest of the month if a limit is hit.

## If the health check fails

The health check hits `/api/system/status`, and that handler does
`import torch` on its first call — the heaviest single moment on a
512 MB instance. If the deploy log shows the service starting and
then being killed/restarted in a loop, or Render reports the health
check failing:

1. Change `healthCheckPath` in `render.yaml` to `/` (the frontend,
   which needs no torch import) and redeploy; or
2. In the Render Dashboard, edit the service's Health Check Path to
   `/` and redeploy.

If the service still OOMs during jobs, the free tier genuinely cannot
run this app, and the next options are the paid fallbacks already
researched in `FREE_HOSTS.md`: Hugging Face PRO ($9/month, the
original Docker Spaces plan, 2 vCPU / 16 GB) or a paid Render plan
($7/month Starter, still only 512 MB — not enough — so the real fix
would be the $25/month 1c-2g plan). The user has no money, so those
are noted here only for completeness; do not buy anything.
