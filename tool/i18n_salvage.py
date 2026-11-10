#!/usr/bin/env python3
"""Salvage for tool/i18n_bulk.py: revert call sites of archeologically
bad keys (values containing unconverted `${`) by restoring the original
source lines recorded in git diff, and drop those keys from the ARBs."""
import json, re, subprocess, collections

BAD = ['dateformat', 'txTypeTransactiontypeIncome', 'p4', 'e', 'e2', 'e3', 'goal',
       'ispos', 'isinc', 'payPayamountctrlTextIsempty', 'pItem',
       'subscriptionsWhereSS', 'sub', 'itemType', 'stats', 'issymbol',
       'intensityPAtSessionHourTostringP', 'needRequirements',
       'lastMessageMsgLength', 'lastErrorLasterrorLength',
       'currenthourTostringPadleft', 'timeagoSpot', 'spot', 'spot2', 'entry',
       'deletedRemoved', 'editNoteEntry']
CALL = re.compile(r'AppLocalizations\.of\(context\)\.(' + '|'.join(BAD) + r')(\([^)]*\))?')

diff = subprocess.run(['git', 'diff', '-U1', '--', 'lib'], capture_output=True, text=True).stdout
# Parse hunks per file.
file_diffs = collections.defaultdict(list)  # path -> list of (removed, added) line pairs
cur_file, removed, added = None, [], []

def flush():
    if cur_file:
        for r, a in zip(removed, added):
            file_diffs[cur_file].append((r, a))

for line in diff.split('\n'):
    if line.startswith('+++ b/'):
        flush()
        cur_file = line[6:]
        removed, added = [], []
    elif line.startswith('--- ') or line.startswith('@@') or line.startswith('diff ') or line.startswith('index '):
        continue
    elif line.startswith('-') and cur_file:
        removed.append(line[1:])
    elif line.startswith('+') and cur_file:
        added.append(line[1:])
flush()

restored = 0
unpaired = []
for path, pairs in file_diffs.items():
    src_lines = open(path, encoding='utf8').read().split('\n')
    changed = False
    for r, a in pairs:
        if not CALL.search(a):
            continue
        # Find the current line corresponding to `a` (it should still exist).
        idx = next((i for i, l in enumerate(src_lines) if l == a), None)
        if idx is None:
            unpaired.append((path, a.strip()[:80]))
            continue
        indent = a[:len(a) - len(a.lstrip())]
        src_lines[idx] = indent + r.lstrip()
        restored += 1
        changed = True
    if changed:
        open(path, 'w', encoding='utf8').write('\n'.join(src_lines))

for loc, path in [('en', 'lib/l10n/app_en.arb'), ('ja', 'lib/l10n/app_ja.arb'),
                  ('ar', 'lib/l10n/app_ar.arb'), ('hi', 'lib/l10n/app_hi.arb')]:
    data = json.load(open(path, encoding='utf8'))
    for k in BAD:
        data.pop(k, None)
        data.pop('@' + k, None)
    json.dump(data, open(path, 'w', encoding='utf8'), ensure_ascii=False, indent=2)
    open(path, 'a', encoding='utf8').write('\n')

print('call sites restored:', restored)
print('unpaired:', len(unpaired))
for u in unpaired[:10]:
    print(u)
