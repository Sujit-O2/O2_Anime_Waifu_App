# O2-WAIFU PC Companion Daemon

FastAPI server for Fedora/Linux to handle remote tasks from the phone.

## Setup
```bash
cd pc_companion_daemon
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
# edit .env with a strong token
uvicorn main:app --host 0.0.0.0 --port 8765
```

## Endpoints
- `GET /health` — health check
- `POST /plan/submit` — submit a plan (auth required)
- `GET /tasks` — list tasks
- `GET /tasks/{id}` — get task
- `POST /tasks/{id}/run` — run task
- `POST /shell?cmd=...` — run shell command
- `GET /files?path=...` — list files

## Auth
All protected endpoints require `Authorization: Bearer <TOKEN>` header.

## Pairing
From phone: scan QR or enter IP:port + token manually.
Recommended: use Tailscale for secure remote access.
