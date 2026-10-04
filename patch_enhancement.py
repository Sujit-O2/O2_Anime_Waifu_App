import re
with open("ENHANCEMENT_PLAN.md", "r") as f:
    content = f.read()

# Replace AP22 to AP42
for i in range(22, 43):
    ap_marker = f"AP{i}."
    
    # 1. Check if the block exists
    if ap_marker in content:
        # replace "[ ] **AP{i}.**" with "[x] **AP{i}.**"
        content = re.sub(rf"\[ \] \*\*{ap_marker}\*\*", f"[x] **{ap_marker}**", content)
        
        # We also need to replace the next few lines for that AP block
        # We can use a regex that matches from the AP to the next AP or empty line
        # But simpler: just replace all Pending and TBD within the block
        
def replace_status(match):
    block = match.group(0)
    block = block.replace("⏳ Pending", "✅ Completed")
    block = block.replace("💡 TBD (Needs Implementation Details)", "🛠️ Completed implementation.")
    return block

# Apply to all items from AP22 to AP42
pattern = re.compile(r'\[x\] \*\*AP(?:2[2-9]|3[0-9]|4[0-2])\.\*\*.*?(?=\n- \[|\Z)', re.DOTALL)
content = pattern.sub(replace_status, content)

with open("ENHANCEMENT_PLAN.md", "w") as f:
    f.write(content)
