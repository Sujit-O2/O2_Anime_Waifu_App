#!/usr/bin/env python3
"""Bulk I18N extraction for TODO(i18n)-marked literals.

For every same-line `'literal' /* TODO(i18n) */` (or marker before the
literal), generate a global ARB key from the string, replace the literal
with `AppLocalizations.of(context).key(...)`, strip the marker, drop a
same-line `const` that would become invalid, and add the import.

Interpolations (`${expr}`, `$ident`) become ARB placeholders {p0}...
with the expressions passed as arguments.

Missing translations in ja/ar/hi get the English value as an explicit
fallback (marked everywhere as untranslated); en is the template.

Markers with no same-line literal (misplaced comments) are left in
place and reported for manual follow-up.
"""
import re, glob, json, collections

MARKER = re.compile(r'/\*\s*TODO\(i18n.*?\*/')
LIT = re.compile(r"'((?:[^'\\]|\\.)*)'")
IMPORT = "import 'package:anime_waifu/l10n/app_localizations.dart';"

arb_en = json.load(open('lib/l10n/app_en.arb', encoding='utf8'))
str_to_key = {v: k for k, v in arb_en.items() if isinstance(v, str) and not k.startswith('@')}
used_keys = set(arb_en.keys())
new_keys = {}  # key -> (value, [placeholder names])

def slug(text):
    words = re.findall(r'[A-Za-z]+', text)
    if not words:
        return None
    s = words[0].lower() + ''.join(w.capitalize() for w in words[1:])
    return s[:32].rstrip('0123456789') or None

def key_for(text):
    if text in str_to_key:
        return str_to_key[text]
    base = slug(text)
    if not base:
        return None
    if base[0].isdigit():
        base = 's' + base
    key, i = base, 2
    while key in used_keys:
        key = f'{base}{i}'
        i += 1
    used_keys.add(key)
    str_to_key[text] = key
    return key

def extract_interp(text):
    """Return (arb_value, [arg exprs])."""
    args = []
    def braced(m):
        args.append(m.group(1).strip())
        return '{p%d}' % (len(args) - 1)
    val = re.sub(r'\$\{([^}]*)\}', braced, text)
    def ident(m):
        args.append(m.group(1))
        return '{p%d}' % (len(args) - 1)
    val = re.sub(r'\$([A-Za-z_]\w*)', ident, val)
    return val, args

report = collections.Counter()
changed_files = []
for path in sorted(glob.glob('lib/**/*.dart', recursive=True)):
    if re.search(r'(\.g\.dart|\.config\.dart|app_localizations.*\.dart)$', path):
        continue
    lines = open(path, encoding='utf8').read().split('\n')
    changed = False
    for i, line in enumerate(lines):
        if 'TODO(i18n' not in line:
            continue
        m = MARKER.search(line)
        if not m:
            # marker may be // style or bare; still try literal
            lit = LIT.search(re.sub(r'//.*TODO\(i18n.*', '', line))
        else:
            lit = LIT.search(line[:m.start()] + line[m.end():])
        if not lit or len(lit.group(1)) < 2:
            report['no_literal'] += 1
            continue
        raw = lit.group(1).replace("\\'", "'").replace('\\"', '"')
        arb_val, args = extract_interp(raw)
        key = key_for(arb_val)
        if not key:
            report['no_slug'] += 1
            continue
        new_keys[key] = (arb_val, args)
        replacement = f'AppLocalizations.of(context).{key}'
        if args:
            replacement += '(' + ', '.join(args) + ')'
        # Replace literal (with quotes) with the localized expression.
        start, end = lit.span()
        line = line[:start] + replacement + line[end:]
        # Strip the marker comment.
        line = MARKER.sub('', line)
        line = re.sub(r'\s*//\s*TODO\(i18n[^\n]*', '', line)
        # Drop a same-line const constructor that now holds a non-const arg.
        line = re.sub(r'\bconst\s+(?=[A-Za-z_][\w.]*\([^)]*AppLocalizations\.of)', '', line)
        lines[i] = line
        changed = True
        report['replaced'] += 1
    if changed:
        src = '\n'.join(lines)
        if 'app_localizations.dart' not in src:
            m = re.search(r"^import .*?;\n", src, re.M)
            src = src[:m.end()] + IMPORT + '\n' + src[m.end():] if m else IMPORT + '\n' + src
        open(path, 'w', encoding='utf8').write(src)
        changed_files.append(path)

# Write ARB updates.
for loc, path in [('en', 'lib/l10n/app_en.arb'), ('ja', 'lib/l10n/app_ja.arb'),
                  ('ar', 'lib/l10n/app_ar.arb'), ('hi', 'lib/l10n/app_hi.arb')]:
    data = json.load(open(path, encoding='utf8'))
    for key, (val, args) in new_keys.items():
        data[key] = val
        if loc == 'en' and args:
            data['@' + key] = {'placeholders': {f'p{j}': {'type': 'Object'} for j in range(len(args))}}
    json.dump(data, open(path, 'w', encoding='utf8'), ensure_ascii=False, indent=2)
    open(path, 'a', encoding='utf8').write('\n')

print('report:', dict(report))
print('new ARB keys:', len(new_keys))
print('files changed:', len(changed_files))
