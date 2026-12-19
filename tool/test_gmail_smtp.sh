#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if [ ! -f .env ]; then
  echo "Missing .env" >&2
  exit 1
fi

export MAIL_TEST_MODE="${1:-single}"
export MAIL_TEST_TO="${2:-sujitswain077@gmail.com}"

python3 - <<'PY'
import os
import smtplib
import ssl
from email.message import EmailMessage
from email.mime.image import MIMEImage
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from pathlib import Path

for raw in Path(".env").read_text().splitlines():
    line = raw.strip()
    if not line or line.startswith("#") or "=" not in line:
        continue
    key, value = line.split("=", 1)
    os.environ.setdefault(key.strip(), value.strip().strip('"').strip("'"))

user = os.environ.get("GMAIL_SMTP_USER", "").strip()
password = os.environ.get("GMAIL_SMTP_APP_PASSWORD", "").replace(" ", "").strip()
recipient = os.environ.get("MAIL_TEST_TO", "").strip()
mode = os.environ.get("MAIL_TEST_MODE", "single").strip().lower()

if not user or not password:
    raise SystemExit("Set GMAIL_SMTP_USER and GMAIL_SMTP_APP_PASSWORD in .env")
if not recipient:
    raise SystemExit("Recipient is empty")

persona_by_template = {
    "email1.html": "zero_two",
    "email2.html": "rem",
    "email3.html": "zero_two",
    "email4.html": "mikasa",
    "email5.html": "rem",
    "email6.html": "celty",
}
image_url = "https://i.ibb.co/5xnnZ59t/6226495638011489047-121.jpg"
cid = "waifuimg"

def build_template_message(template: Path) -> EmailMessage:
    html = template.read_text()
    persona = persona_by_template.get(template.name, "zero_two")
    avatar = Path(f"assets/img/{persona}/avatar.webp").read_bytes()
    html = html.replace(image_url, f"cid:{cid}")

    message = MIMEMultipart("related")
    message["From"] = user
    message["To"] = recipient
    message["Subject"] = f"O2 template test: {template.name}"
    message.attach(MIMEText(html, "html", "utf-8"))

    image = MIMEImage(avatar, _subtype="webp")
    image.add_header("Content-ID", f"<{cid}>")
    image.add_header("Content-Disposition", "inline", filename=f"{persona}.webp")
    message.attach(image)
    return message

def build_plain_message() -> EmailMessage:
    message = EmailMessage()
    message["From"] = user
    message["To"] = recipient
    message["Subject"] = "O2 Gmail SMTP test"
    message.set_content("Gmail SMTP is working from the O2 app.")
    return message

context = ssl.create_default_context()
with smtplib.SMTP_SSL("smtp.gmail.com", 465, context=context, timeout=30) as server:
    server.login(user, password)
    if mode == "all":
        templates = sorted(Path("assets/template").glob("email*.html"))
        for template in templates:
            server.send_message(build_template_message(template))
            print(f"Sent {template.name} to {recipient}")
    else:
        server.send_message(build_plain_message())
        print(f"Sent Gmail SMTP test to {recipient}")
PY
