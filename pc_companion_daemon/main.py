import os
import subprocess
import uuid
from datetime import datetime
from typing import Optional

from fastapi import FastAPI, HTTPException, Depends, Header
from pydantic import BaseModel

app = FastAPI(title="O2-WAIFU PC Companion Daemon", version="1.0.0")

TOKEN = os.environ.get("O2_DAEMON_TOKEN", "change-me-in-production")
PORT = int(os.environ.get("O2_DAEMON_PORT", "8765"))

# In-memory task store (replace with DB for persistence)
_tasks: dict = {}


def _auth(authorization: Optional[str] = Header(None)):
    if authorization != f"Bearer {TOKEN}":
        raise HTTPException(status_code=401, detail="Unauthorized")


class PlanIn(BaseModel):
    goal: str
    steps: list = []


class TaskResult(BaseModel):
    task_id: str
    status: str
    output: Optional[str] = None
    error: Optional[str] = None


@app.get("/health")
def health():
    return {"status": "ok", "time": datetime.utcnow().isoformat(), "host": os.uname().nodename}


@app.post("/plan/submit", dependencies=[Depends(_auth)])
def submit_plan(plan: PlanIn):
    pid = str(uuid.uuid4())
    _tasks[pid] = {
        "id": pid,
        "goal": plan.goal,
        "steps": plan.steps,
        "status": "queued",
        "created_at": datetime.utcnow().isoformat(),
        "result": None,
    }
    return {"plan_id": pid, "status": "queued"}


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
    try:
        # Example: run a shell command from step args
        cmd = task.get("steps", [{}])[0].get("args", {}).get("cmd", "echo 'no cmd'")
        result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=60)
        task["status"] = "completed"
        task["result"] = {
            "stdout": result.stdout,
            "stderr": result.stderr,
            "returncode": result.returncode,
        }
    except Exception as e:
        task["status"] = "failed"
        task["result"] = {"error": str(e)}
    return task


@app.post("/shell", dependencies=[Depends(_auth)])
def run_shell(cmd: str):
    try:
        result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=30)
        return {"stdout": result.stdout, "stderr": result.stderr, "returncode": result.returncode}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/files", dependencies=[Depends(_auth)])
def list_files(path: str = "."):
    try:
        entries = os.listdir(path)
        return {"path": path, "entries": entries}
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=PORT)
