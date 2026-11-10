#!/usr/bin/env python3
"""Repair pass: truncate junk after localized calls; drop const ancestors
for const_eval errors."""
import re, json, glob

arb = json.load(open('lib/l10n/app_en.arb', encoding='utf8'))
keys = sorted([k for k in arb if not k.startswith('@')], key=len, reverse=True)
CALL = re.compile(r'AppLocalizations\.of\(context\)\.')

def balanced(line, start):
    i = line.find('(', start)
    if i == -1:
        return '', start
    d = 0
    for j in range(i, len(line)):
        if line[j] == '(':
            d += 1
        elif line[j] == ')':
            d -= 1
            if d == 0:
                return line[i:j + 1], j + 1
    return line[i:], len(line)

fixed = 0
for path in sorted(glob.glob('lib/**/*.dart', recursive=True)):
    lines = open(path, encoding='utf8').read().split('\n')
    changed = False
    for i, line in enumerate(lines):
        m = CALL.search(line)
        if not m:
            continue
        rest = line[m.end():]
        key = next((k for k in keys if rest.startswith(k)), None)
        if not key:
            continue
        args, endpos = balanced(line, m.end() + len(key))
        tail = line[endpos:].strip()
        if tail == '' or tail[0] in ',;)]}:?+*/%<>=!&|.':
            # Note: '/' could be division or residue; check for '*/' or '*/'
            if tail.startswith('*/') or tail.startswith('/ '):
                pass  # junk below
            else:
                continue
        # Corrupt tail: rebuild line as prefix-before-call + call + comma
        comma = ',' if (',' in tail or line.rstrip().endswith(',')) else ''
        prefix = line[:m.start()]
        lines[i] = f'{prefix}AppLocalizations.of(context).{key}{args}{comma}'
        fixed += 1
        changed = True
    if changed:
        open(path, 'w', encoding='utf8').write('\n'.join(lines))
print('junk-after-call fixed:', fixed)

# Const ancestors from analyzer output.
import subprocess
out = subprocess.run(['dart', 'analyze', '--no-fatal-warnings', 'lib'],
                     capture_output=True, text=True, timeout=280).stdout
for m in re.finditer(r'error - (\S+):(\d+):\d+ - .*const_eval_method_invocation', out):
    path, lineno = 'lib/' + m.group(1), int(m.group(2))
    lines = open(path, encoding='utf8').read().split('\n')
    for j in range(lineno - 1, max(-1, lineno - 8), -1):
        if re.search(r'\bconst\s+[A-Z]', lines[j]):
            lines[j] = re.sub(r'\bconst\s+', '', lines[j], count=1)
            open(path, 'w', encoding='utf8').write('\n'.join(lines))
            print('dropped const:', path, j + 1)
            break
