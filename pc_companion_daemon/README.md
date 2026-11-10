# O2-WAIFU PC Companion Daemon

FastAPI service for a Fedora/Linux PC. The daemon accepts authenticated plans, runs a small allowlist of desktop actions, and exposes a shared directory listing.

## Setup

Use Python 3.10 or newer. Create a virtual environment, install the requirements, copy `.env.example` to `.env`, create `~/O2Shared`, and set `O2_DAEMON_TOKEN` to a randomly generated value of at least 32 characters. For example, generate one with `python3 -c "import secrets; print(secrets.token_urlsafe(48))"`.

Start on loopback for local development:

```bash
uvicorn main:app --host 127.0.0.1 --port 8765 --env-file .env
```

For phone access, use a private network such as Tailscale and configure the host and firewall accordingly. Do not expose the daemon directly to the public internet. Set `O2_SHARED_DIR` to a dedicated directory before starting; file listings are confined to that directory.

## Endpoints

- `GET /health` — health check
- `POST /plan/submit` — submit a plan with allowlisted steps
- `GET /tasks` and `GET /tasks/{id}` — inspect queued task state
- `POST /tasks/{id}/run` — execute the submitted allowlisted steps
- `GET /files?path=...` — list entries under `O2_SHARED_DIR`
- `WS /ws` — authenticated ping/pong connection for the companion transport
- Authenticated mobile requests can submit and run the daemon's allowlisted app/media plan steps.

Protected HTTP requests and WebSocket upgrades require `Authorization: Bearer <TOKEN>`. The phone pairing screen accepts an HTTPS host and token, keeps the token in secure device storage, verifies the WebSocket handshake, and can launch Firefox or send a media command. Desktop actions are limited to Firefox, Chromium, Spotify, VS Code, VLC, and `playerctl` media commands. Arbitrary shell execution is not exposed.

The WebSocket endpoint provides token-authenticated transport only. QR pairing, one-time pairing-code exchange, file transfer, and automated code tasks remain before the desktop bridge is end-to-end complete.
