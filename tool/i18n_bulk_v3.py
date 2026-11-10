#!/usr/bin/env python3
"""Bulk I18N extraction v3: marker-before-literal pattern only.

`/* TODO(i18n) */ 'literal'` — the literal is searched AFTER the
marker within the original line, so spans are exact (v1's bug was
searching a concatenated string). Same skip rules as v2.
"""
import re, glob, json, collections

MARKER = re.compile(r'/\*\s*TODO\(i18n.*?\*/')
LIT = re.compile(r"'((?:[^'\\]|\\.)*)'")
IMPORT = "import 'package:anime_waifu/l10n/app_localizations.dart';"
KW = {'assert','async','await','break','case','catch','class','const','continue',
      'default','do','else','enum','export','extends','extension','external',
      'factory','false','final','finally','for','get','if','import','in','is',
      'late','library','mixin','new','null','on','operator','part','rethrow',
      'return','set','static','super','switch','sync','this','throw','true',
      'try','typedef','var','void','while','with','yield','abstract','as',
      'covariant','dynamic','implements','interface','native','show','hide'}

arb_en = json.load(open('lib/l10n/app_en.arb', encoding='utf8'))
str_to_key = {v: k for k, v in arb_en.items() if isinstance(v, str) and not k.startswith('@')}
used = set(arb_en.keys())
new_keys = {}

def slug(text):
    words = re.findall(r'[A-Za-z]+', text)
    if not words:
        return None
    s = words[0].lower() + ''.join(w.capitalize() for w in words[1:])
    s = s[:32]
    if s in KW:
        s += 'Str'
    return s or None

def key_for(text):
    if text in str_to_key:
        return str_to_key[text]
    base = slug(text)
    if not base:
        return None
    if base[0].isdigit():
        base = 's' + base
    key, i = base, 2
    while key in used:
        key = f'{base}{i}'
        i += 1
    used.add(key)
    str_to_key[text] = key
    return key

def interp(text):
    args = []
    def braced(m):
        args.append(m.group(1).strip())
        return '{p%d}' % (len(args) - 1)
    val = re.sub(r'\$\{([^{}]*)\}', braced, text)
    def ident(m):
        args.append(m.group(1))
        return '{p%d}' % (len(args) - 1)
    return re.sub(r'\$([A-Za-z_]\w*)', ident, val), args

report = collections.Counter()
for path in sorted(glob.glob('lib/**/*.dart', recursive=True)):
    if re.search(r'(\.g\.dart|\.config\.dart|app_localizations.*\.dart)$', path):
        continue
    lines = open(path, encoding='utf8').read().split('\n')
    changed = False
    for i, line in enumerate(lines):
        m = MARKER.search(line)
        if not m:
            continue
        lit = LIT.search(line, m.end())
        if not lit or len(lit.group(1)) < 2:
            report['skipped'] += 1
            continue
        raw = lit.group(1)
        if "\\'" in raw:
            report['skipped_nested_quote'] += 1
            continue
        text, args = interp(raw.replace('\\"', '"'))
        if '${' in text:
            report['skipped_unconverted_interp'] += 1
            continue
        key = key_for(text)
        if not key:
            report['skipped_no_slug'] += 1
            continue
        new_keys[key] = (text, args)
        repl = f'AppLocalizations.of(context).{key}'
        if args:
            repl += '(' + ', '.join(args) + ')'
        s0, s1 = lit.span()
        line = line[:s0] + repl + line[s1:]
        line = MARKER.sub('', line)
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

for loc, path in [('en', 'lib/l10n/app_en.arb'), ('ja', 'lib/l10n/app_ja.arb'),
                  ('ar', 'lib/l10n/app_ar.arb'), ('hi', 'lib/l10n/app_hi.arb')]:
    data = json.load(open(path, encoding='utf8'))
    for key, (val, args) in new_keys.items():
        data.setdefault(key, val)
        if loc == 'en' and args and ('@' + key) not in data:
            data['@' + key] = {'placeholders': {f'p{j}': {'type': 'Object'} for j in range(len(args))}}
    # Unescape Dart escapes in values.
    def unesc(s):
        out, j = [], 0
        while j < len(s):
            if s[j] == '\\' and j + 1 < len(s):
                out.append({'n':'\n','t':'\t','r':'\r','"':'"',"'":"'",'\\':'\\','$':'$'}.get(s[j+1], s[j+1]))
                j += 2
            else:
                out.append(s[j]); j += 1
        return ''.join(out)
    for k, v in list(data.items()):
        if isinstance(v, str) and '\\' in v:
            data[k] = unesc(v)
    json.dump(data, open(path, 'w', encoding='utf8'), ensure_ascii=False, indent=2)
    open(path, 'a', encoding='utf8').write('\n')

print('report:', dict(report))
print('new keys:', len(new_keys))
