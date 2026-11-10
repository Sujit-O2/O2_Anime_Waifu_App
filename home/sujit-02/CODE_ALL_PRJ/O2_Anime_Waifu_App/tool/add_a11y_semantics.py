#!/usr/bin/env python3
"""Apply semantic labels to IconButton widgets (AL14 accessibility standard)."""
import re
import sys
from pathlib import Path

ICON_LABEL_MAP = {
    'clear': 'Clear text', 'visibility': 'Show text', 'visibility_off': 'Hide text',
    'favorite': 'Like this', 'favorite_border': 'Unlike this', 'add': 'Add',
    'remove': 'Remove', 'search': 'Search', 'more_horiz': 'More options',
    'more_vert': 'More options', 'menu': 'Open menu', 'close': 'Close',
    'arrow_back': 'Go back', 'arrow_forward': 'Go forward', 'done': 'Done',
    'save': 'Save', 'delete': 'Delete', 'edit': 'Edit', 'settings': 'Open settings',
    'info': 'Information', 'warning': 'Warning', 'error': 'Error',
    'check': 'Confirm', 'cancel': 'Cancel', 'refresh': 'Refresh',
    'navigate_next': 'Next', 'navigate_before': 'Previous',
}


def get_label(icon_name):
    if not icon_name:
        return 'Action'
    key = icon_name.strip().split()[-1].rstrip(')')
    if 'Icons.' in key:
        key = key.split('Icons.')[-1].strip()
    key = key.replace('const', '').strip()
    return ICON_LABEL_MAP.get(key, 'Action')


def extract_body(block):
    m = re.search(r'onPressed:\s*\(', block)
    if not m:
        return ''
    start = m.end()
    depth = 1
    end = start
    while end < len(block) and depth > 0:
        if block[end] == '(':
            depth += 1
        elif block[end] == ')':
            depth -= 1
        end += 1
    return block[start:end - 1]


def process_file(path):
    content = path.read_text(encoding='utf-8')
    if 'semanticIconButton' in content:
        return 0
    if "import 'package:flutter/material.dart';" in content:
        if 'semantic_helpers' not in content:
            content = content.replace(
                "import 'package:flutter/material.dart';",
                "import 'package:flutter/material.dart';\n"
                "import 'package:anime_waifu/core/accessibility/semantic_helpers.dart';",
                1,
            )
    original = content

    # Multi-line IconButton: icon before onPressed
    pattern = re.compile(
        r'IconButton\(\s*'
        r'(?:(?!IconButton\()).)*?'
        r'Icon\(([^)]+)\)\s*,'
        r'(?:(?!IconButton\()).)*?'
        r'onPressed:\s*\(.*?\)'
        r'\s*\)',
        re.MULTILINE | re.DOTALL,
    )

    def replace_multi(m):
        full = m.group(0)
        if 'semantic_icon_button' in full.lower():
            return full
        icon_m = re.search(r'Icon\(([^)]+)\)', full)
        if not icon_m:
            return full
        label = get_label(icon_m.group(1))
        hint = None
        tob = re.search(r'tooltip:\s*[\'"]([^\'"]+)[\'"]', full)
        if tob:
            hint = tob.group(1)
        op_m = re.search(r'onPressed:\s*\(', full)
        if not op_m:
            return full
        body = extract_body(full)
        out = f"semanticIconButton(\n  label: {label!r},\n  icon: {icon_m.group(0)},\n  onPressed: ({body}"
        if hint:
            out += f",\n  tooltip: {hint!r}"
        return out + '\n)'

    content = pattern.sub(lambda m: replace_multi(m.group(0)), content)

    # Single-line IconButton
    def replace_single(m):
        block = m.group(0)
        if 'semantic_icon_button' in block.lower():
            return block
        icon_m = re.search(r'Icon\(([^)]+)\)', block)
        if not icon_m:
            return block
        label = get_label(icon_m.group(1))
        hint = None
        tob = re.search(r'tooltip:\s*[\'"]([^\'"]+)[\'"]', block)
        if tob:
            hint = tob.group(1)
        op_m = re.search(r'onPressed:\s*\(', block)
        if not op_m:
            return block
        body = block[op_m.end():]
        body = body.rstrip().rstrip(',').strip()
        out = f"semanticIconButton(\n  label: {label!r},\n  icon: {icon_m.group(0)},\n  onPressed: ({body}"
        if hint:
            out += f",\n  tooltip: {hint!r}"
        return out + '\n)'

    content = re.sub(r'IconButton\([^;]*?\)', lambda m: replace_single(m.group(0)) if 'IconButton(' in m.group(0) else m.group(0), content)

    if content != original:
        path.write_text(content, encoding='utf-8')
        return 1
    return 0


def main():
    if len(sys.argv) < 2:
        print('Usage: python3 add_a11y_semantics.py <files_or_dirs...>')
        sys.exit(1)
    files = []
    for arg in sys.argv[1:]:
        p = Path(arg)
        if p.is_dir():
            files.extend(p.rglob('*.dart'))
        elif p.is_file():
            files.append(p)

    modified = 0
    for f in files:
        if f.name in ('app_localizations.dart', 'app_localizations_en.dart',
                      'app_localizations_ar.dart', 'app_localizations_ja.dart',
                      'app_localizations_hi.dart'):
            continue
        m = process_file(f)
        if m:
            modified += m
            try:
                rel = f.relative_to(Path.cwd())
            except ValueError:
                rel = f.name
            print('Modified: ' + str(rel))
    print('Total modified: ' + str(modified) + '.')


if __name__ == '__main__':
    main()
