#!/usr/bin/env python3
"""Final reconstruction of corrupt lines from tool/i18n_bulk.py."""
import re, json

arb = json.load(open('lib/l10n/app_en.arb', encoding='utf8'))

OVERRIDES = {
    # (file, key-fragment in line) -> full replacement line content (no indent)
    ('lib/config/v2_upgrade_kit.dart', 'cancel1'):
        "                child: Text(AppLocalizations.of(context).cancel),",
    ('lib/screens/financial/budget_coach_page.dart', 'txType'):
        "                        '${tx.type == TransactionType.income ? '+' : '-'}${_money(tx.amount)}',",
    ('lib/screens/financial/investment_companion_page.dart', 'ispos'):
        "                '${isPos ? '+' : ''}${gainPct.toStringAsFixed(1)}%',",
    ('lib/screens/financial/quick_pay_page.dart', 'payPayamount'):
        "                        '${_payAmountCtrl.text.isEmpty ? '0' : _payAmountCtrl.text}',",
    ('lib/screens/financial/expense_split_page.dart', 'e31'):
        "                      '\\\\$${e['perPerson']}/ea',",
    ('lib/screens/financial/subscription_tracker_page.dart', 'subn'):
        "                '\\\\$${sub['price']}/mo',",
    ('lib/screens/memory_ai/enhanced_dream_journal_page.dart', 'issymbol'):
        "                  '${isSymbol ? 'Symbol' : 'Theme'} • ${pattern.occurrences} appearances',",
    ('lib/screens/games/battle_cry_page.dart', 'rallies'):
        "            'Rallies all nearby allies with a powerful war cry\\n'",
    ('lib/screens/games/berserker_fury_page.dart', 'transforms'):
        "            'Transforms into a raging berserker for 8 seconds\\n'",
}

CALL = re.compile(r'/AppLocalizations\.of\(context\)\.([A-Za-z_]\w*)')

def balanced_args(line, start):
    """start = index just after key name. Return (args_str, end_idx)."""
    i = line.find('(', start)
    if i == -1:
        return '', start
    depth = 0
    for j in range(i, len(line)):
        if line[j] == '(':
            depth += 1
        elif line[j] == ')':
            depth -= 1
            if depth == 0:
                return line[i:j + 1], j + 1
    return line[i:], len(line)

import glob
fixed = 0
for path in sorted(glob.glob('lib/**/*.dart', recursive=True)):
    lines = open(path, encoding='utf8').read().split('\n')
    changed = False
    for i, line in enumerate(lines):
        m = CALL.search(line)
        if not m:
            continue
        indent = line[:len(line) - len(line.lstrip())]
        handled = False
        for (f, frag), repl in OVERRIDES.items():
            if path == f and frag in line:
                lines[i] = repl
                handled = True
                break
        if not handled:
            key = m.group(1)
            if key not in arb:
                print('KEY MISSING, needs manual:', path, i + 1, key)
                continue
            args, _ = balanced_args(line, m.end())
            comma = ',' if line.rstrip().endswith(',') or "'," in line[-6:] else ''
            lines[i] = f'{indent}AppLocalizations.of(context).{key}{args}{comma}'
        fixed += 1
        changed = True
    if changed:
        open(path, 'w', encoding='utf8').write('\n'.join(lines))
print('fixed:', fixed)
