import base64
import hashlib
import hmac
import os
import subprocess
import uuid
from datetime import datetime, timezone
from pathlib import Path
from typing import Annotated, Literal, Optional

from dotenv import load_dotenv
from fastapi import Depends, FastAPI, Header, HTTPException, WebSocket, WebSocketDisconnect
from pydantic import BaseModel, Field

# Load .env from the daemon directory so O2_DAEMON_TOKEN etc. are available
# without requiring the user to manually export shell variables.
load_dotenv(dotenv_path=Path(__file__).parent / ".env", override=False)

app = FastAPI(title="O2-WAIFU PC Companion Daemon", version="1.2.0")

TOKEN = os.environ.get("O2_DAEMON_TOKEN", "")
PORT = int(os.environ.get("O2_DAEMON_PORT", "8765"))
HOST = os.environ.get("O2_DAEMON_HOST", "127.0.0.1")
SHARED_DIR = Path(os.environ.get("O2_SHARED_DIR", str(Path.home() / "O2Shared"))).expanduser().resolve()
_tasks: dict[str, dict] = {}
_allowed_apps = {"firefox", "chromium", "spotify", "code", "vlc"}
_allowed_media_commands = {"play", "pause", "play-pause", "next", "previous", "stop"}
_allowed_code_tasks = {
    "git_status": ["git", "status", "--short"],
    "git_diff": ["git", "diff", "--stat"],
    "git_log": ["git", "log", "-n", "5", "--oneline"],
    "test": ["python3", "-m", "unittest", "discover"],
    "check": ["git", "status"],
}


def _auth(authorization: Annotated[Optional[str], Header()] = None):
    if len(TOKEN) < 32:
        raise HTTPException(status_code=503, detail="Daemon token is not configured")
    supplied = authorization.removeprefix("Bearer ") if authorization else ""
    if not hmac.compare_digest(supplied.encode("utf-8"), TOKEN.encode("utf-8")):
        raise HTTPException(status_code=401, detail="Unauthorized")


class PlanStep(BaseModel):
    action: Literal["launch_app", "media_control", "code_task"]
    app: Optional[str] = None
    command: Optional[str] = None
    task: Optional[str] = None


class PlanIn(BaseModel):
    goal: str = Field(min_length=1, max_length=500)
    steps: list[PlanStep] = Field(default_factory=list, max_length=20)


class FileUploadIn(BaseModel):
    path: str = Field(min_length=1, max_length=500)
    content_base64: str


def _run_step(step: dict) -> dict:
    cwd = None
    if step["action"] == "launch_app":
        app_name = (step.get("app") or "").strip().lower()
        if app_name not in _allowed_apps:
            raise ValueError("Application is not in the daemon allowlist")
        command = [app_name]
    elif step["action"] == "media_control":
        media_command = (step.get("command") or "").strip().lower()
        if media_command not in _allowed_media_commands:
            raise ValueError("Media command is not in the daemon allowlist")
        command = ["playerctl", media_command]
    elif step["action"] == "code_task":
        task_name = (step.get("task") or "").strip().lower()
        if task_name not in _allowed_code_tasks:
            raise ValueError(f"Code task '{task_name}' is not in the daemon allowlist: {list(_allowed_code_tasks.keys())}")
        command = _allowed_code_tasks[task_name]
        cwd = str(SHARED_DIR)
    else:
        raise ValueError(f"Unsupported action: {step['action']}")

    result = subprocess.run(
        command,
        cwd=cwd,
        shell=False,
        capture_output=True,
        text=True,
        timeout=30,
        check=False,
    )
    return {
        "command": command,
        "stdout": result.stdout[-4000:],
        "stderr": result.stderr[-4000:],
        "returncode": result.returncode,
    }


@app.get("/health", dependencies=[Depends(_auth)])
def health():
    return {"status": "ok", "time": datetime.now(timezone.utc).isoformat()}


@app.get("/pairing/info", dependencies=[Depends(_auth)])
def pairing_info():
    """Generates pairing metadata and URI for instant QR-code mobile pairing."""
    fingerprint = hashlib.sha256(TOKEN.encode("utf-8")).hexdigest()[:8]
    qr_uri = f"o2waifu://pair?host={HOST}&port={PORT}&token={TOKEN}"
    return {
        "host": HOST,
        "port": PORT,
        "fingerprint": fingerprint,
        "qr_uri": qr_uri,
        "shared_dir": str(SHARED_DIR),
        "protocol": "https/wss",
    }


@app.websocket("/ws")
async def websocket_endpoint(websocket: WebSocket):
    if len(TOKEN) < 32:
        await websocket.close(code=1013, reason="Daemon token is not configured")
        return
    authorization = websocket.headers.get("authorization", "")
    supplied = authorization.removeprefix("Bearer ")
    if not hmac.compare_digest(supplied.encode("utf-8"), TOKEN.encode("utf-8")):
        await websocket.close(code=4401, reason="Unauthorized")
        return

    await websocket.accept()
    try:
        while True:
            message = await websocket.receive_json()
            if message == {"type": "ping"}:
                await websocket.send_json({"type": "pong"})
            else:
                await websocket.send_json({"type": "error", "message": "Unsupported message"})
    except WebSocketDisconnect:
        return


@app.post("/plan/submit", dependencies=[Depends(_auth)])
def submit_plan(plan: PlanIn):
    plan_id = str(uuid.uuid4())
    _tasks[plan_id] = {
        "id": plan_id,
        "goal": plan.goal,
        "steps": [step.model_dump() for step in plan.steps],
        "status": "queued",
        "created_at": datetime.now(timezone.utc).isoformat(),
        "result": None,
    }
    return {"plan_id": plan_id, "status": "queued"}


@app.get("/tasks", dependencies=[Depends(_auth)])
def list_tasks():
    return list(_tasks.values())


@app.get("/tasks/{task_id}", dependencies=[Depends(_auth)])
def get_task(task_id: str):
    if task_id not in _tasks:
        raise HTTPException(status_code=404, detail="Task not found")
    return _tasks[task_id]


@app.post("/tasks/{task_id}/run", dependencies=[Depends(_auth)])
def run_task(task_id: str):
    if task_id not in _tasks:
        raise HTTPException(status_code=404, detail="Task not found")

    task = _tasks[task_id]
    task["status"] = "running"
    results = []
    try:
        for step in task["steps"]:
            result = _run_step(step)
            results.append(result)
            if result["returncode"] != 0:
                task["status"] = "failed"
                task["result"] = {"steps": results}
                return task
        task["status"] = "completed"
        task["result"] = {"steps": results}
    except (OSError, subprocess.TimeoutExpired, ValueError) as error:
        task["status"] = "failed"
        task["result"] = {"steps": results, "error": str(error)}
    return task


@app.get("/files", dependencies=[Depends(_auth)])
def list_files(path: str = "."):
    try:
        requested = (SHARED_DIR / path).resolve()
        if requested != SHARED_DIR and SHARED_DIR not in requested.parents:
            raise HTTPException(status_code=400, detail="Path must stay inside the shared directory")
        entries = sorted(p.name for p in requested.iterdir())[:500]
        return {"path": str(requested.relative_to(SHARED_DIR)), "entries": entries}
    except HTTPException:
        raise
    except OSError:
        raise HTTPException(status_code=400, detail="Shared directory is unavailable")


@app.post("/files/upload", dependencies=[Depends(_auth)])
def upload_file(payload: FileUploadIn):
    """Safely writes a file from base64 bytes into the shared directory."""
    try:
        requested = (SHARED_DIR / payload.path).resolve()
        if requested != SHARED_DIR and SHARED_DIR not in requested.parents:
            raise HTTPException(status_code=400, detail="Path must stay inside the shared directory")
        requested.parent.mkdir(parents=True, exist_ok=True)
        raw_bytes = base64.b64decode(payload.content_base64)
        requested.write_bytes(raw_bytes)
        return {
            "status": "ok",
            "path": str(requested.relative_to(SHARED_DIR)),
            "bytes_written": len(raw_bytes),
        }
    except HTTPException:
        raise
    except Exception as error:
        raise HTTPException(status_code=400, detail=f"File upload failed: {error}")


@app.get("/files/download", dependencies=[Depends(_auth)])
def download_file(path: str):
    """Reads a file from the shared directory and returns base64 content."""
    try:
        requested = (SHARED_DIR / path).resolve()
        if requested != SHARED_DIR and SHARED_DIR not in requested.parents:
            raise HTTPException(status_code=400, detail="Path must stay inside the shared directory")
        if not requested.is_file():
            raise HTTPException(status_code=404, detail="File not found")
        raw_bytes = requested.read_bytes()
        return {
            "path": str(requested.relative_to(SHARED_DIR)),
            "size": len(raw_bytes),
            "content_base64": base64.b64encode(raw_bytes).decode("ascii"),
        }
    except HTTPException:
        raise
    except OSError as error:
        raise HTTPException(status_code=400, detail=f"File download failed: {error}")


if __name__ == "__main__":
    import uvicorn

    print("=" * 60)
    print(" 🖥️  O2-WAIFU PC Companion Daemon v1.2.0")
    print(f" 🔗 Host: {HOST}:{PORT}")
    print(f" 📂 Shared Directory: {SHARED_DIR}")
    if len(TOKEN) >= 32:
        fingerprint = hashlib.sha256(TOKEN.encode("utf-8")).hexdigest()[:8]
        print(f" 🔑 Token Fingerprint: {fingerprint}")
        print(f" 📱 Mobile Pairing URI: o2waifu://pair?host={HOST}&port={PORT}&token={TOKEN[:6]}...[REDACTED]")
    else:
        print(" ⚠️  WARNING: Set O2_DAEMON_TOKEN (at least 32 characters) before starting.")
    print("=" * 60)

    uvicorn.run(app, host=HOST, port=PORT)
