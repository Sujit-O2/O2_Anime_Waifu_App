#!/usr/bin/env python3
"""FEAT-DEV-005 — Missing Translation Validator.

Scans ``lib/l10n/*.arb`` for key parity across locales (source of truth:
``app_en.arb``) and scans Dart sources for hardcoded user-facing strings
(``Text('...')`` literals longer than 3 chars that should live in ARB).

Usage:
    python3 tool/check_translations.py [--warn-only] [--strict-hardcoded]
                                       [--root DIR] [--max-hardcoded N]

Exit codes: 0 = parity OK (and, with --strict-hardcoded, no hardcoded
strings); 1 = missing/extra ARB keys (or hardcoded hits in strict mode).
``--warn-only`` downgrades missing-key failures to warnings (exit 0).
"""
import argparse
import json
import re
import sys
from collections import Counter
from pathlib import Path

TEXT_RE = re.compile(r"""Text\(\s*(?:const\s+)?['"]([^'"]{4,})['"]""")
# Heuristic allowlist: strings that are intentionally not localised.
ALLOW_PATTERNS = [
    re.compile(r"^https?://"),
    re.compile(r"^[^\w]*$"),          # pure punctuation / emoji
    re.compile(r"^\d"),               # version numbers, counts
    re.compile(r"\$"),                # interpolated (caught by regex anyway)
]


def arb_keys(path: Path) -> set:
    data = json.loads(path.read_text(encoding="utf-8"))
    return {k for k in data if not k.startswith("@")}


def check_parity(l10n_dir: Path):
    arb_files = sorted(l10n_dir.glob("*.arb"))
    if not arb_files:
        print(f"No ARB files in {l10n_dir}")
        return False
    source = None
    for f in arb_files:
        if f.name == "app_en.arb":
            source = f
            break
    if source is None:
        source = arb_files[0]
    src_keys = arb_keys(source)
    print(f"Source: {source.name} ({len(src_keys)} keys)")
    ok = True
    total_missing = 0
    for f in arb_files:
        keys = arb_keys(f)
        missing = sorted(src_keys - keys)
        extra = sorted(keys - src_keys)
        print(f"\n{f.name}: {len(keys)} keys")
        if missing:
            ok = False
            total_missing += len(missing)
            print(f"  MISSING ({len(missing)}): " + ", ".join(missing[:20])
                  + (" ..." if len(missing) > 20 else ""))
        if extra:
            print(f"  EXTRA   ({len(extra)}): " + ", ".join(extra[:20])
                  + (" ..." if len(extra) > 20 else ""))
        if not missing and not extra:
            print("  OK — full parity")
    print(f"\nParity: {'OK' if ok else f'FAILED ({total_missing} missing keys)'}")
    return ok


def check_hardcoded(lib_dir: Path, max_report: int = 25):
    counts = Counter()
    examples = {}
    for dart in sorted(lib_dir.rglob("*.dart")):
        if "l10n" in dart.parts:  # generated localizations
            continue
        text = dart.read_text(encoding="utf-8", errors="ignore")
        for m in TEXT_RE.finditer(text):
            s = m.group(1).strip()
            if len(s) <= 3:
                continue
            if any(p.search(s) for p in ALLOW_PATTERNS):
                continue
            rel = str(dart.relative_to(lib_dir.parent))
            counts[rel] += 1
            examples.setdefault(rel, s[:60])
    total = sum(counts.values())
    print(f"\nHardcoded Text('...') literals (>3 chars): {total} "
          f"across {len(counts)} files (heuristic — review before migrating)")
    for path, n in counts.most_common(max_report):
        print(f"  {n:4d}  {path}  e.g. {examples[path]!r}")
    if len(counts) > max_report:
        print(f"  ... and {len(counts) - max_report} more files")
    return total


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--warn-only", action="store_true",
                    help="report missing keys but exit 0")
    ap.add_argument("--strict-hardcoded", action="store_true",
                    help="also fail when hardcoded strings are found")
    ap.add_argument("--root", default=".",
                    help="repo root (default: current directory)")
    ap.add_argument("--max-hardcoded", type=int, default=25)
    args = ap.parse_args()

    root = Path(args.root)
    parity_ok = check_parity(root / "lib" / "l10n")
    hardcoded = check_hardcoded(root / "lib", max_report=args.max_hardcoded)

    failed = False
    if not parity_ok:
        failed = True
    if args.strict_hardcoded and hardcoded > 0:
        failed = True

    if failed and args.warn_only:
        print("\nRESULT: warnings only (--warn-only) — exiting 0")
        return 0
    print(f"\nRESULT: {'FAIL' if failed else 'PASS'}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
