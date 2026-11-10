#!/usr/bin/env python3
"""Restore lines corrupted by tool/i18n_bulk.py's offset bug (marker
before literal). A corrupt line contains `/AppLocalizations`,
`i18n):` residue, or a `.keyi18n` fragment. Originals come from git diff
(removed lines), paired 1:1 with added lines within each hunk."""
import re, subprocess, collections

CORRUPT = re.compile(r'(/AppLocalizations|i18n\):|\.finali18n|\.live\(i18n)')

diff = subprocess.run(['git', 'diff', '-U0', '--', 'lib'], capture_output=True, text=True).stdout
file_pairs = collections.defaultdict(list)
cur, removed, added = None, [], []

def flush():
    if cur:
        for r, a in zip(removed, added):
            file_pairs[cur].append((r, a))

for line in diff.split('\n'):
    if line.startswith('+++ b/'):
        flush(); cur = line[6:]; removed, added = [], []
    elif line.startswith('-') and cur and not line.startswith('---'):
        removed.append(line[1:])
    elif line.startswith('+') and cur and not line.startswith('+++'):
        added.append(line[1:])
flush()

restored = 0
missed = []
for path, pairs in file_pairs.items():
    src = open(path, encoding='utf8').read().split('\n')
    changed = False
    for r, a in pairs:
        if not CORRUPT.search(a):
            continue
        idx = next((i for i, l in enumerate(src) if l == a), None)
        if idx is None:
            missed.append((path, a.strip()[:70]))
            continue
        src[idx] = r
        restored += 1
        changed = True
    if changed:
        open(path, 'w', encoding='utf8').write('\n'.join(src))
print('restored:', restored, 'missed:', len(missed))
for m in missed[:10]:
    print(m)
