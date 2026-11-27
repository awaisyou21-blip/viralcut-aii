# Free hosts for viralcut-ai — researched 2026-11-27

## Why this file exists

Hugging Face Docker Spaces were the original plan, but on 2026-11-27 a live
check of huggingface.co/new-space showed **Docker and Gradio are
disabled/Paid — "Gradio and Docker Spaces require a paid plan. Static
Spaces stay free."** A Static Space cannot run Python, so it is **not** a
host for this app. This file finds a replacement.

Paid fallback for reference: **Hugging Face PRO is $9/month** and unlocks
Docker Spaces on the original CPU Basic hardware (2 vCPU, 16 GB RAM, 50 GB
disk, $0/hour). That is the cheapest "change nothing" option if the user
ever decides to pay. Sources: huggingface.co/pricing, checked
Nov 2026 by multiple independent pricing trackers.

## What the app actually needs

Read from `~/workspace/viralcut-ai/` on 2026-11-27 (no code was changed):

- **Stack:** FastAPI + uvicorn (`uvicorn backend.main:app`), serves the
  pre-built React frontend from `frontend/dist/` at `/`, plus a WebSocket
  at `/ws` for live job progress.
- **Heavy deps** (`requirements.txt`): `openai-whisper`, `torch>=2.1.0`,
  `opencv-python`, `yt-dlp`, `numpy`, `scipy`, plus a system **FFmpeg**
  binary (the Dockerfile installs it with apt). `comtypes` is Windows-only
  and unused on Linux.
- **Storage:** SQLite database plus `data/{downloads,audio,clips,subtitles,
  cache}` — all on local disk. Nothing survives a container restart on a
  host with an ephemeral filesystem, so clips must be downloaded promptly.
- **Default Whisper model is `base`** (`model_size: str = "base"` in
  `backend/main.py`). Whisper `base` alone is ~1 GB of weights; torch +
  OpenCV + FFmpeg on top means a running job realistically needs
  **2–4 GB of RAM**. 1 GB is an absolute minimum and only works with the
  `tiny` model, and even then it is tight. **Any host offering 512 MB
  fails this app outright, whatever else it offers.**
- **Long jobs:** a clip job runs for minutes in a background thread
  (`JobEngine`), with the browser holding a WebSocket open. Hosts that
  kill idle containers, cap a single request at a few minutes, or cap
  uploads at ~32 MB will break it (the `/api/jobs/upload` route takes
  whole video files).
- **How the code gets onto a host:** the code is not yet in the GitHub
  repo `awaisyou21-blip/viralcut-aii` — the push is still paused pending
  the user's explicit yes after the safety warning about copying
  third-party code. Every host below that deploys from git needs that
  push (or a manual file upload) first.

## Verdict in one table

| Host | Free RAM | Always on? | Docker / Python + FFmpeg? | Card? | Verdict |
|---|---|---|---|---|---|
| **1. Oracle Cloud Always Free** | **2 OCPU / 12 GB** (Ampere ARM) | Yes | Yes — full VM, you install Docker | Yes, for verification | **Best free fit. Only free option with enough RAM.** Hardest setup. |
| **2. Northflank Sandbox** | 0.5 vCPU / **1 GB** inside the $20 credit | Yes, "always on, no sleeping" | Yes — Docker image / git | Contradiction: pricing page says no card; billing docs say a payment method is required | Easiest managed option, but **1 GB RAM is below what `base` needs** — `tiny` model only, may OOM. |
| **3. Google Cloud Run** | Up to 8 vCPU / **32 GiB** per instance, paid from a monthly free allowance | No — scales to zero | Yes — any container image | Yes, billing account required | Generous allowance, but **not a drop-in deploy**: scale-to-zero can kill background jobs, 32 MB upload limit, WebSocket burns the allowance. |
| **4. Modal** | Any size, paid from **$30/month credit** | No — serverless, scales to zero | Python functions, not a uvicorn server | Yes, card on file required | Lots of compute, but **needs a code rewrite** (no long-running server, no `/ws`). |
| Railway trial | 2 vCPU / 1 GB, 30 days only | Yes during trial | Yes | No for trial | Test only. Then $1/month, 0.5 GB cap. |
| Sevalla trial | 0.3 CPU / 0.3 GB paid pods | — | Yes | Card required | Test only ($20 one-time credit). |
| AWS free plan | From $100 credit | Depends | Yes | Usually not required | Test only — account closes after 6 months. |
| Render free | 512 MB, 0.1 CPU | No, sleeps 15 min | Yes | No | **Ruled out (RAM).** |
| Koyeb free | 512 MB, 0.1 vCPU | No, sleeps 1 h | Yes | Yes, $29 hold; new users may need Pro $29/mo | **Ruled out (RAM + card).** |
| Fly.io | No free tier for new orgs | — | Yes | Yes, after $1/7-day trial | **Ruled out as free.** |
| PythonAnywhere free | ~512 MB disk, 100 CPU-s/day | No always-on task | WSGI only; FastAPI ASGI is experimental; outbound internet allowlisted (YouTube/yt-dlp likely blocked) | No | **Ruled out.** |
| Replit Starter | Closed to new builders | — | — | Card for trial | **Ruled out.** Published app expires after 30 days. |
| Zeabur free | Manages your own server only | — | Shared cluster closed to new projects Mar 2026 | No | **Ruled out as a host.** |
| Google e2-micro | 1 GB | Yes | Yes, VM | Yes, billing account | **Ruled out (RAM + 1 GB/month egress).** |
| Back4app free | 256 MB | Not stated | Yes | No | **Ruled out (RAM).** |
| Deta Space | — | — | — | — | **Dead — shut down 17 Oct 2024.** |
| Hugging Face Static | n/a | Yes | **No — static HTML only** | No | **Ruled out — cannot run Python.** |

---

## 1. Oracle Cloud Always Free — the top choice (best free fit)

**What it is:** a real virtual machine you rent for $0 forever, not a
managed platform. You install Docker on it yourself and run the app's
Dockerfile exactly as written (with an ARM rebuild — see below).

**Exact free limits (Oracle's own docs, docs.oracle.com — "Always Free
Resources", re-checked in the 2026-11-27 research):**

- Ampere A1 (Arm) `VM.Standard.A1.Flex`: first **1,500 OCPU-hours and
  9,000 GB-hours per month**, which Oracle says is equivalent to
  **2 OCPUs and 12 GB of memory** always on.
  - ⚠️ **This was cut during 2026.** Older articles still say 4 OCPU /
    24 GB. Oracle's docs now say 2 OCPU / 12 GB, confirmed by Oracle's
    own community announcement ("OCI Always Free: Updated Ampere A1
    Compute Allocation"). 12 GB is still far more than this app needs.
- 2× AMD `VM.Standard.E2.1.Micro` VMs (1/8 OCPU, 1 GB each) — too small
  for this app, ignore them.
- **200 GB** of block volume storage (boot volume minimum 47 GB per
  instance) and **10 TB/month outbound data**.
- No expiry date while you stay inside Always Free limits. A $300
  credit for 30 days is also offered for other services; it is separate
  and not needed.

**Why it passes:** 12 GB RAM is the only free allowance that comfortably
fits torch + Whisper `base` + OpenCV + FFmpeg with headroom for a video
job. The VM never sleeps, the disk is persistent (SQLite and clips
survive restarts), and you control the firewall and ports.

**Honest limits — read before choosing it:**

1. **A credit/debit card is required at sign-up** for identity
   verification (secondary sources report a ~$1 temporary hold that is
   cancelled; Oracle's own pages do not state the amount — verify at
   sign-up). Nothing is charged while you stay inside Always Free
   limits, but a card must exist on the account.
2. **Capacity is scarce.** "Out of host capacity" errors for the free
   Arm shape are common; reports from Aug–Nov 2026 describe many
   rejected launch attempts over hours, trying different regions/zones.
   The usual fix people report is upgrading the account to Pay As You
   Go — Always Free resources on a PAYG account still bill $0, but
   capacity opens up. Do **not** create paid resources on a PAYG
   account or you will be billed for those.
3. **Idle VMs can be reclaimed.** Oracle may reclaim an Always Free
   instance if, over 7 days, its CPU (95th percentile), network and
   (on Arm) memory use all stay under 20%. A clipper that sits unused
   for a week is at risk — run a job or some traffic at least weekly,
   and keep backups of anything important.
4. **It is ARM, not x86.** The Dockerfile's `python:3.10-slim` base
   image has an arm64 variant, apt FFmpeg works on Arm, and CPU-only
   PyTorch publishes `linux_aarch64` wheels on its CPU index
   (`download.pytorch.org/whl/cpu`, since PyTorch 2.4+); opencv-python,
   numpy and scipy also publish aarch64 wheels. So the image should
   build natively on the VM — but this is **not verified by a build**;
   if any wheel is missing for Python 3.10/aarch64, pip will try to
   compile from source and the build can fail or take very long.
   Build the image **on the VM itself** (native arm64), do not build an
   x86 image on another machine and copy it over.
5. **You are the sysadmin.** You patch Ubuntu, open ports, set up
   HTTPS, manage SSH keys, and back up `data/` yourself. There is no
   dashboard "deploy" button.
6. **Phone-only user warning:** the Oracle console works in a phone
   browser, but SSH terminal work from a phone is painful. This is the
   biggest practical drawback for this user, who has no computer. The
   managed options below are all easier from a phone — they just do not
   have enough free RAM.

**Concrete next steps (top choice):**

1. User creates an Oracle Cloud account at oracle.com/cloud/free
   (email + card for verification). Choose a home region — Always Free
   A1 instances only exist in the home region, and some regions have
   worse capacity than others; if one region shows "out of host
   capacity", try another availability domain in the same region, then
   another region at sign-up time.
2. In the console: Compute → Instances → Create Instance → Ubuntu
   22.04/24.04 LTS → Shape `VM.Standard.A1.Flex`, **2 OCPUs, 12 GB
   RAM** (check it shows the "Always Free-eligible" badge) → boot
   volume 47 GB (minimum; it comes out of the 200 GB allowance).
   Add an SSH key (generate one on the phone or in the console if
   offered) and open ports 80/443 in the security list.
3. SSH in, install Docker (Docker's own install guide for Ubuntu
   covers arm64), then get the code onto the VM — either `git clone`
   the GitHub repo (needs the paused push to `awaisyou21-blip/
   viralcut-aii` to happen first) or upload the files.
4. On the VM: `docker build -t viralcut-ai .` then run it with
   `docker run -d -p 80:7860 -e PORT=7860 viralcut-ai`
   (the Dockerfile already listens on `0.0.0.0:${PORT:-7860}`).
   Open `http://<VM public IP>` on the phone and paste a YouTube link.
5. Set a budget alert in the Oracle console on day one so a mistake
   cannot silently become a bill.

---

## 2. Northflank Sandbox — easiest managed option (RAM is the catch)

**Exact free limits (northflank.com/pricing, read 2026-11-27):**

- **Sandbox: $0, up to $20/month of resources** on Northflank Cloud,
  **2 services, 2 jobs, 1 database**, **"Always on, no sleeping"**,
  1 BYOC cluster (up to 12 vCPU / 48 GB — your own cloud bills that).
- Compute is billed per second: $0.01667/vCPU-hour + $0.00833/GB-hour.
  Fixed plans: `nf-compute-50` (0.5 vCPU, 1 GB) = **$12.00/month** —
  fits inside the $20 credit. `nf-compute-100-2` (1 vCPU, 2 GB) =
  $24/month — **does not fit**; it would bill $4 over the credit.
- Deploys from git or a Docker registry image; volumes included.

**Why it is #2:** it is the only managed platform in this list that is
free, always on, and needs no Linux admin — a dashboard deploy from a
phone is realistic. One service on the 0.5 vCPU / 1 GB plan runs all
month inside the credit.

**Why it is not #1:** the biggest service that fits free is **1 GB of
RAM**. That is below what Whisper `base` needs. It would only work with
the `tiny` model (`model_size: "tiny"`), one short video at a time, and
even that may OOM during a job. There is no free way to get 2 GB here.

**Card contradiction — flag it:** the pricing page says Sandbox is
"No card needed", but Northflank's billing docs (and several Nov 2026
checks) say a valid payment method is required before creating any
resources, to prevent abuse. Expect to be asked for a card at sign-up;
verify on the day.

**Concrete next steps:**

1. Sign up at northflank.com (Sandbox plan), add a payment method if
   asked.
2. Create a project → service from the GitHub repo (or a Docker image
   built from the repo's Dockerfile) on the `nf-compute-50` plan
   (0.5 vCPU, 1 GB, $12/month — inside the credit). Set the start
   command to `uvicorn backend.main:app --host 0.0.0.0 --port $PORT
   --workers 1` and expose the service's public URL.
3. Set the Whisper model to `tiny` for every job and test one short
   YouTube video first. If it OOMs, this host cannot run the app free.

---

## 3. Google Cloud Run — generous allowance, not a drop-in deploy

**Exact free limits (cloud.google.com/run/pricing, checked Nov 2026):**

- Request-based billing: **180,000 vCPU-seconds, 360,000 GiB-seconds
  and 2 million requests free per month**, per billing account
  (shared across projects). Instance-based billing: 240,000 vCPU-s /
  450,000 GiB-s.
- Per instance: up to **8 vCPU, 32 GiB memory**, 1,000 concurrent
  requests, request timeout up to **60 minutes** (default 5 min).
  WebSockets are supported (as long-running HTTP requests, subject to
  the timeout; the client must reconnect).
- 1 GB/month outbound data from North America is free.

**The maths that matters:** at 2 vCPU / 4 GiB, the 360,000 GiB-seconds
cover 90,000 seconds ≈ **25 hours of instance time per month**. At
1 vCPU / 2 GiB it is ≈ 50 hours. A service that stays warm all month
(720 hours) blows through the free allowance in 2–8 days depending on
size. It only stays free for spiky, occasional use.

**Why it is not a drop-in deploy of this exact code:**

1. **Scale-to-zero kills background jobs.** `JobEngine` runs jobs in
   background threads after the POST returns. If no request is active,
   Cloud Run can stop the container mid-job. The correct Cloud Run
   shape is a **Job** (up to 24 h) for the clipping work plus a thin
   service for the frontend — that is a code change, not a redeploy.
2. **32 MB HTTP request limit.** A video upload bigger than 32 MB
   fails on a Cloud Run service. The YouTube-link route is unaffected
   (the server downloads the video itself), but `/api/jobs/upload`
   would need direct-to-storage uploads.
3. **WebSocket burns the allowance.** While `/ws` is open, the
   instance is "active" and billed for CPU/RAM the whole time.
4. **Billing account + card required**, and anything past the free
   totals is charged — set a budget alert and a billing cap before
   deploying, or a busy month becomes a bill.
5. Filesystem is ephemeral/in-memory; `data/` does not survive.

**Use it if:** the user only clips a few short YouTube videos a month
and accepts a rework to Cloud Run Jobs. Do not use it as a one-click
redeploy of the current code.

---

## 4. Modal — $30/month of compute, but a rewrite

**Exact limits (modal.com/pricing, checked Nov 2026):**

- **Starter plan $0/month, $30 of compute credits renewed monthly.**
  CPU $0.047 per physical-core-hour, memory $0.008/GiB-hour, volumes
  $0.09/GiB-month (first 1 TiB free), egress $0.04/GiB above 1 TiB.
- A 1-core / 4 GiB container costs ~$0.079/hour, so $30 buys
  **~380 hours/month** — far more compute than Cloud Run's free tier,
  and GPUs are available if ever wanted (T4 $0.59/hour).
- **A card is required on file**; anything past $30 is charged unless
  a workspace budget cap of $30 is set first (Modal's budget is a hard
  cap — set it before deploying).

**Why it is #4, not higher:** Modal runs serverless Python functions,
not a long-running uvicorn server. There is no persistent `/ws`
WebSocket server and no always-on process; the app would need to be
restructured into Modal functions + a Modal volume for `data/` + a
`web_endpoint` for the frontend. That is real rework, not a deploy.

---

## Trials only (not free homes)

- **Railway:** one-time **$5 credit for 30 days**, no card, trial cap
  2 vCPU / 1 GB per service. After that the Free plan gives **$1/month**
  and caps services at 1 vCPU / **0.5 GB**. Good for a 30-day test of
  the deploy flow; it cannot host the app free afterwards.
  Hobby is $5/month (includes $5 of usage) and can run 2 GB — the
  cheapest honest paid PaaS route after HF PRO.
- **Sevalla (Kinsta):** static sites free only. Apps start at $5/month
  (Hobby H1: 0.3 CPU / **0.3 GB** — far too small); first company gets
  a one-time **$20 credit**. A 2 CPU / 4 GB pod is $80/month.
- **AWS free plan:** **$100 credit at sign-up** (up to $100 more for
  trying services), but the account **closes after 6 months** or when
  credits run out. Learning only.

## Ruled out — do not retry these

- **Render free:** 512 MB RAM, 0.1 CPU, sleeps after 15 min idle,
  no persistent disk, free Postgres expires after 30 days. Already
  ruled out; re-confirmed Nov 2026.
- **Koyeb free:** one instance, 512 MB RAM, 0.1 vCPU, 2 GB SSD,
  sleeps after 1 hour, no volumes. Card required with a $29
  authorisation hold; Nov 2026 reports say new users now need the
  Pro plan ($29/month) to sign up. Fails on RAM anyway.
- **Fly.io:** no free tier for new organisations (plans discontinued
  Oct 2024). New accounts get a **$1 trial for 7 days** and trial
  machines stop after 5 minutes of running. Cheapest paid machine is
  shared-cpu-1x / 256 MB at $2.19/month; a 2 GB machine is roughly
  $12–14/month once extra RAM is added.
- **PythonAnywhere free (Beginner):** 1 web app, 512 MB storage,
  100 CPU-seconds/day, WSGI only (FastAPI/ASGI is experimental),
  outbound internet restricted to an allowlist (YouTube is not on it,
  so yt-dlp would almost certainly fail), no always-on/scheduled
  tasks, and new free web apps expire after 1 month.
- **Replit:** the Starter free plan is closed to new builders; new
  accounts get a 3-day Core trial (card required). A published app
  expires after 30 days; always-on hosting is a Reserved VM from
  $15/month on top of Core at $20/month.
- **Zeabur:** the Free plan only manages a server you own elsewhere.
  Its shared cluster — the part that used to host free services —
  stopped taking new projects on 15 Mar 2026. Dev is $5/month plus
  the server cost, billed separately.
- **Google e2-micro (Always Free VM):** 1 non-preemptible VM in
  us-west1/us-central1/us-east1 only, 30 GB standard disk, but only
  **1 GB RAM and 1 GB/month egress**. Video clip downloads alone
  would blow the egress allowance; RAM fails the app anyway.
- **Back4app Containers free:** 0.25 CPU, **256 MB RAM**, 100 GB
  transfer; the pricing page states no hours or sleep rule.
- **Azure Container Apps:** same monthly grant as Cloud Run
  (180,000 vCPU-s, 360,000 GiB-s, 2M requests, Consumption plan
  only), Azure subscription required. Same drop-in problems as
  Cloud Run; only worth it if the user is already on Azure.
- **Deta Space:** shut down 17 Oct 2024; the site returns errors.
  Dead.
- **Hugging Face Static Spaces:** free, but static HTML only — no
  Python, no FFmpeg, no Whisper. Not a host for this app.

## Recommendation

1. **Try Oracle Cloud Always Free first** — it is the only free host
   that meets the RAM need (2 OCPU / 12 GB), stays on, and keeps
   files. Accept that setup is the hardest, a card is needed, capacity
   may take repeated tries, and SSH from a phone is painful.
2. **If Oracle fails or is too hard from a phone, try Northflank
   Sandbox** — the easiest free deploy, always on — but only with the
   `tiny` Whisper model, and expect that it may OOM on `base`.
3. **If the user will pay anything, HF PRO at $9/month** is the
   cheapest no-change option (the original Dockerfile and DEPLOY.md
   work as written), followed by Railway Hobby at $5/month.
4. **Do not create a Hugging Face Static Space** for this app, and do
   not spend time on Render/Koyeb/Fly.io/PythonAnywhere/Replit free
   tiers — they fail on RAM or no longer exist as free tiers.

## Sources (checked 2026-11-27)

- Oracle Always Free resources (official docs):
  https://docs.oracle.com/iaas/Content/FreeTier/resourceref.htm
  — 1,500 OCPU-hours / 9,000 GB-hours per month = 2 OCPU / 12 GB;
  200 GB block storage. Oracle community announcement confirming
  the cut from 4 OCPU / 24 GB: community.oracle.com (discussion
  970310, "OCI Always Free: Updated Ampere A1 Compute Allocation").
- Northflank pricing (official): https://northflank.com/pricing
  — Sandbox $0, up to $20/month of resources, 2 services / 2 jobs /
  1 database, always on, no sleeping; nf-compute-50 (0.5 vCPU, 1 GB)
  $12.00/month. Card requirement contradicted between the pricing
  page ("No card needed") and billing docs (payment method required).
- Google Cloud Run pricing (official): cloud.google.com/run/pricing
  — 180,000 vCPU-seconds, 360,000 GiB-seconds, 2M requests/month
  (request-based); max 8 vCPU / 32 GiB; 60-minute max request timeout.
- Modal pricing (official): modal.com/pricing — Starter $0 with $30
  monthly credits; CPU $0.047/core-hour, memory $0.008/GiB-hour.
- Hugging Face PRO $9/month unlocking Docker Spaces:
  huggingface.co/pricing (via pricing trackers checked Nov 2026).
- Free Docker hosting comparison, every provider page opened
  31 Oct 2026 and re-checked 14 Nov 2026:
  https://xcloud.host/best-free-docker-hosting/
  — Render 750 h / 15-min sleep; Koyeb 512 MB / 1-h sleep; Fly.io
  $1 trial only; Railway $5 trial then $1/month; AWS $100 credit,
  account closes after 6 months; Azure Container Apps grant.
- Railway, Koyeb, Fly.io, PythonAnywhere, Replit, Zeabur, Sevalla,
  Deta, Back4app, Google e2-micro figures: each provider's own
  pricing/docs pages as summarised by independent trackers checked
  Nov 2026 (see the per-host sections above for the exact numbers).

*Prices and free tiers change often — re-check the provider's own
pricing page on the day an account is created, before entering a card.
Nothing in this file was deployed, no account was created, and no
files were uploaded. The app code was not modified.*
