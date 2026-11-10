#!/usr/bin/env python3
"""Codemod: ERR_EMPTY_CATCH remediation (retained fix).

Empty `catch (_) {}` blocks silently swallow errors. This rewrites
them to `catch (e, stackTrace) { debugPrint('Ignoring error in
<file>: $e\\n$stackTrace'); }`, adding a flutter/foundation import
when the file has no Flutter import yet.

NOTE: an earlier bulk pass that added an (unused) stackTrace param
to all ~1,150 bare catches was reverted: the analyzer's
unused_catch_stack lint fires on every unused stackTrace, so a bare
param without forwarding is not a fix. Non-empty bare catches that
already handle/log the error were left as-is.
"""
import re, glob

SKIP = re.compile(r'(\.g\.dart|\.config\.dart|app_localizations.*\.dart)$')

changed = 0
for path in sorted(glob.glob('lib/**/*.dart', recursive=True)):
    if SKIP.search(path):
        continue
    src = open(path, encoding='utf8').read()
    new = re.sub(
        r'\bcatch\s*\(\s*_\s*\)\s*\{\s*\}',
        "catch (e, stackTrace) {\n"
        "        debugPrint('Ignoring error in "
        + path.split('/')[-1] + ": $e\\n$stackTrace');\n"
        "      }",
        src,
    )
    if new != src:
        if not re.search(r"import 'package:flutter/(foundation|material|widgets|cupertino)\.dart'", new):
            m = re.search(r"^import .*?;\n", new, re.M)
            if m:
                new = new[:m.end()] + "import 'package:flutter/foundation.dart';\n" + new[m.end():]
            else:
                new = "import 'package:flutter/foundation.dart';\n" + new
        open(path, 'w', encoding='utf8').write(new)
        changed += 1

print(f'empty-catch fixes applied to {changed} files')
