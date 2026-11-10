#!/usr/bin/env python3
"""Realign git-diff hunks for bulk-i18n files back to original content.

Pairing rules per hunk (removed R, added A):
- A line that is a pure import addition -> skip (will be re-added).
- A[i] with AppPalette and R[j] with Color(0x -> palette pair.
- Otherwise pair R[j] <-> A[i] in order.
"""
import subprocess, collections, re

diff = subprocess.run(['git', 'diff', '-U0', '--', 'lib'], capture_output=True, text=True).stdout

# Files touched by bulk i18n: removed lines containing TODO(i18n).
files = set()
cur = None
for line in diff.split('\n'):
    if line.startswith('+++ b/'):
        cur = line[6:]
    elif line.startswith('-') and 'TODO(i18n' in line and cur:
        files.add(cur)
files.discard('lib/debug/wakeword_debug.dart')
print('files to realign:', len(files))

IMPORT = re.compile(r"^import 'package:anime_waifu/(l10n/app_localizations|config/app_palette)\.dart';")

def realign_hunk(R, A):
    out = []
    i = j = 0
    while i < len(A) and j < len(R):
        a, r = A[i], R[j]
        if IMPORT.match(a):
            i += 1
            continue
        if 'AppPalette.' in a and 'Color(0x' in r:
            out.append(r); i += 1; j += 1; continue
        out.append(r); i += 1; j += 1
    # Leftovers: remaining R are originals whose A counterpart was an
    # import/palette line already consumed; remaining A are additions
    # with no original (shouldn't happen except imports).
    out.extend(R[j:])
    return out

# Parse diff into per-file hunks of (removed, added, context placeholder)
cur = None
hunks = collections.defaultdict(list)
R, A = [], []
def flush():
    if cur and (R or A):
        hunks[cur].append((list(R), list(A)))
for line in diff.split('\n'):
    if line.startswith('+++ b/'):
        flush(); cur = line[6:]; R, A = [], []
    elif line.startswith('@@'):
        flush(); R, A = [], []
    elif line.startswith('-') and cur and not line.startswith('---'):
        R.append(line[1:])
    elif line.startswith('+') and cur and not line.startswith('+++'):
        A.append(line[1:])
flush()

for path in files:
    # Rebuild file: start from current content and replace each hunk's
    # added lines with realigned originals, locating hunks by content.
    src = open(path, encoding='utf8').read().split('\n')
    for R, A in hunks[path]:
        if not any('TODO(i18n' in r or 'AppLocalizations.of(context)' in a for r, a in zip(R, A)):
            continue  # not a bulk hunk; leave palette/catch changes alone
        realigned = realign_hunk(R, A)
        # Find A block in src.
        start = None
        for s in range(len(src) - len(A) + 1):
            if src[s:s + len(A)] == A:
                start = s
                break
        if start is None:
            print('HUNK NOT FOUND:', path, A[0][:60] if A else '')
            continue
        src[start:start + len(A)] = realigned
    open(path, 'w', encoding='utf8').write('\n'.join(src))
print('done')
