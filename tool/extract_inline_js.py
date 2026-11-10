#!/usr/bin/env python3
"""Extract the inline <script> from the VRM overlay HTML for static inspection."""
import re
import sys

SRC = "lib/widgets/vrm/vrm_companion_overlay.dart"
OUT = "tool/_inline_vrm_script.js"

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
code = sm.group(1)
with open(OUT, "w", encoding="utf-8") as f:
    f.write(code)

bt = code.count("`")
print("chars:", len(code))
print("backticks:", bt)
print("odd backticks (unclosed template literal):", bt % 2)
print("lines with template substitution (\${):", code.count("${"))
print("unclosed single-quoted strings:", code.count("'") % 2)
print("unclosed double-quoted strings:", code.count('"') % 2)
print("wrote", OUT)
