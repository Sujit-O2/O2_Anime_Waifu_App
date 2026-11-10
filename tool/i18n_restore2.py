#!/usr/bin/env python3
"""Second salvage pass: restore remaining corrupt lines by matching
removed git-diff lines via the ARB value of the (valid) key."""
import re, subprocess, collections, json

arb = json.load(open('lib/l10n/app_en.arb', encoding='utf8'))
diff = subprocess.run(['git', 'diff', '-U0', '--', 'lib'], capture_output=True, text=True).stdout
removed_by_file = collections.defaultdict(list)
cur = None
for line in diff.split('\n'):
    if line.startswith('+++ b/'):
        cur = line[6:]
    elif line.startswith('-') and cur and not line.startswith('---'):
        removed_by_file[cur].append(line[1:])

CALL = re.compile(r'/AppLocalizations\.of\(context\)\.([A-Za-z_]\w*)')
restored = 0
missed = []
for path, removed in removed_by_file.items():
    try:
        src = open(path, encoding='utf8').read().split('\n')
    except FileNotFoundError:
        continue
    used = set()
    changed = False
    for i, line in enumerate(src):
        m = CALL.search(line)
        if not m:
            continue
        key = m.group(1)
        val = arb.get(key, '')
        prefix = val.split('{')[0].strip().strip("'\"")[:18]
        cand = next((r for j, r in enumerate(removed)
                     if j not in used and prefix and prefix in r), None)
        if cand is None:
            missed.append((path, i + 1, line.strip()[:70]))
            continue
        used.add(removed.index(cand))
        src[i] = cand
        restored += 1
        changed = True
    if changed:
        open(path, 'w', encoding='utf8').write('\n'.join(src))
print('restored:', restored, 'missed:', len(missed))
for m in missed[:15]:
    print(m)
