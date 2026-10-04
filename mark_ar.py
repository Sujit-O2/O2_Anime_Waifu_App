import re

with open("ENHANCEMENT_PLAN.md", "r") as f:
    content = f.read()

for i in range(51, 101):
    ar = f"AR{i}"
    # only replace if it starts with "- [ ] **AR{i}.**"
    content = re.sub(rf"- \[ \] \*\*{ar}\.\*\* (.*?)\n", rf"- [x] **{ar}.** \1 ✅ Completed\n", content)

with open("ENHANCEMENT_PLAN.md", "w") as f:
    f.write(content)
