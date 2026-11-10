import hmac
import os
import subprocess
import uuid
from datetime import datetime, timezone
from pathlib import Path
from typing import Annotated, Literal, Optional

from fastapi import Depends, FastAPI, Header, HTTPException, WebSocket, WebSocketDisconnect
from pydantic import BaseModel, Field

app = FastAPI(title="O2-WAIFU PC Companion Daemon", version="1.1.0")

TOKEN = os.environ.get("O2_DAEMON_TOKEN", "")
PORT = int(os.environ.get("O2_DAEMON_PORT", "8765"))
HOST = os.environ.get("O2_DAEMON_HOST", "127.0.0.1")
SHARED_DIR = Path(os.environ.get("O2_SHARED_DIR", str(Path.home() / "O2Shared"))).expanduser().resolve()
_tasks: dict[str, dict] = {}
_allowed_apps = {"firefox", "chromium", "spotify", "code", "vlc"}
_allowed_media_commands = {"play", "pause", "play-pause", "next", "previous", "stop"}


def _auth(authorization: Annotated[Optional[str], Header()] = None):
    if len(TOKEN) < 32:
        raise HTTPException(status_code=503, detail="Daemon token is not configured")
    supplied = authorization.removeprefix("Bearer ") if authorization else ""
    if not hmac.compare_digest(supplied.encode("utf-8"), TOKEN.encode("utf-8")):
        raise HTTPException(status_code=401, detail="Unauthorized")


class PlanStep(BaseModel):
    action: Literal["launch_app", "media_control"]
    app: Optional[str] = None
    command: Optional[str] = None


class PlanIn(BaseModel):
    goal: str = Field(min_length=1, max_length=500)
    steps: list[PlanStep] = Field(default_factory=list, max_length=20)


def _run_step(step: dict) -> dict:
    if step["action"] == "launch_app":
        app_name = (step.get("app") or "").strip().lower()
        if app_name not in _allowed_apps:
            raise ValueError("Application is not in the daemon allowlist")
        command = [app_name]
    else:
        media_command = (step.get("command") or "").strip().lower()
        if media_command not in _allowed_media_commands:
            raise ValueError("Media command is not in the daemon allowlist")
        command = ["playerctl", media_command]

    result = subprocess.run(
        command,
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


if __name__ == "__main__":
    import uvicorn

    uvicorn.run(app, host=HOST, port=PORT)
