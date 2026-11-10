#!/usr/bin/env python3
"""Extract the inline <script> from vrm_companion_overlay.dart, expand Dart
interpolation (${...}), and write the idle section + probe + bridge to a file
that node can parse standalone."""

import re
import sys

SRC = "lib/widgets/vrm/vrm_companion_overlay.dart"
OUT = "tool/_combined.js"

with open(SRC, encoding="utf-8") as f:
    src = f.read()

m = re.search(r"String _sceneHtml\(.*?(</script></body></html>''';\n?)", src, re.S)
if not m:
    print("FATAL: heredoc not found", file=sys.stderr)
    sys.exit(1)
html = m.group(0)
sm = re.search(r"<script>([\s\S]*?)</script>", html)
if not sm:
    print("FATAL: script tag not found", file=sys.stderr)
    sys.exit(1)
code_full = sm.group(1)

idle_start = code_full.find("const IDLE_TIMEOUT_MS")
if idle_start < 0:
    print("FATAL: idle marker not found", file=sys.stderr)
    sys.exit(1)
idle = code_full[idle_start:]

def expand_dart_interpolation(c):
    def repl(m):
        t = m.group(1).strip()
        if t.startswith("_jsString("):
            return t
        return t.replace("'", "").replace('"', "")
    return re.sub(r"\${([^}]*)}", repl, c)

js = expand_dart_interpolation(idle)

probe = """  globalThis.__probe = {
    isIdle: () => isIdle,
    animationFrameId: () => animationFrameId,
    idleTimerId: () => idleTimerId,
    clockStarted: () => clock ? clock.started : undefined,
    lastActivityTime: () => lastActivityTime,
    lastFrameTime: () => lastFrameTime,
    lastLightingHour: () => lastLightingHour,
    frameCount: () => frameCount,
    IDLE_TIMEOUT_MS: () => IDLE_TIMEOUT_MS,
    IDLE_FRAME_MS: () => IDLE_FRAME_MS,
  };
"""
bridge = """  window.__vrmLoop = {
    scheduleNextFrame, resetIdle, animate,
    isIdle: () => isIdle, animationFrameId: () => animationFrameId,
    idleTimerId: () => idleTimerId, clockStarted: () => clock ? clock.started : undefined,
    IDLE_TIMEOUT_MS, IDLE_FRAME_MS,
    lastActivityTime: () => lastActivityTime,
    lastFrameTime: () => lastFrameTime,
    lastLightingHour: () => lastLightingHour,
    frameCount: () => frameCount,
  };
"""
combined = js + probe + bridge

with open(OUT, "w", encoding="utf-8") as f:
    f.write(combined)

print("idle len:", len(idle))
print("combined len:", len(combined))
print("checks: open={0}, close={1}, backtick={2}".format(
    combined.count("{"), combined.count("}"), combined.count("`")))
