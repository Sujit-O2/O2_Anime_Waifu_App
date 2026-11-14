#!/usr/bin/env python3
"""Autonomous Flutter & Dart Bug Hunter.

Static code inspection engine targeting high-risk Flutter defects:
1. Unmounted setState() calls across async gaps (after await without mounted check)
2. Controller & FocusNode resource memory leaks (missing .dispose())
3. Completely empty catch blocks that swallow errors silently
4. Insecure plaintext HTTP protocol endpoints
"""

import os
import re
import sys
from typing import List, Tuple

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIB_DIR = os.path.join(ROOT, "lib")

# Whitelist namespaces for http:// checks
SAFE_HTTP_PATTERNS = [
    "http://localhost",
    "http://127.0.0.1",
    "http://schemas.android.com",
    "http://schemas.microsoft.com",
    "http://www.w3.org",
    "http://ns.adobe.com",
]


def check_unmounted_setstate() -> List[Tuple[str, int, str]]:
    """Flags setState inside async methods called AFTER an await without mounted check."""
    issues = []
    for dirpath, _, filenames in os.walk(LIB_DIR):
        for fname in filenames:
            if not fname.endswith(".dart"):
                continue
            fpath = os.path.join(dirpath, fname)
            rel = os.path.relpath(fpath, ROOT)
            with open(fpath, "r", encoding="utf-8", errors="ignore") as f:
                lines = f.readlines()

            in_async_method = False
            bracket_depth = 0
            has_awaited = False
            mounted_checked_after_await = False

            for idx, line in enumerate(lines, start=1):
                stripped = line.strip()

                # Ignore comments
                if stripped.startswith("//") or stripped.startswith("/*") or stripped.startswith("*"):
                    continue

                # Detect start of an async function
                if re.search(r'\basync\s*(?:=>|\{)', stripped):
                    in_async_method = True
                    bracket_depth = 0
                    has_awaited = False
                    mounted_checked_after_await = False

                if in_async_method:
                    bracket_depth += line.count("{") - line.count("}")

                    if re.search(r'\bawait\b', stripped):
                        has_awaited = True
                        mounted_checked_after_await = False

                    if has_awaited and "mounted" in stripped:
                        mounted_checked_after_await = True

                    if has_awaited and not mounted_checked_after_await:
                        if re.search(r'\bsetState\s*\(', stripped):
                            issues.append((
                                rel,
                                idx,
                                "setState() called after 'await' across async gap without 'mounted' guard"
                            ))

                    if bracket_depth <= 0 and "}" in stripped:
                        in_async_method = False
                        has_awaited = False
                        mounted_checked_after_await = False

    return issues


def check_empty_catch_blocks() -> List[Tuple[str, int, str]]:
    """Finds catch blocks with 100% empty bodies (no code, no comment)."""
    issues = []
    catch_pattern = re.compile(r'catch\s*\([^\)]*\)\s*\{\s*\}')
    for dirpath, _, filenames in os.walk(LIB_DIR):
        for fname in filenames:
            if not fname.endswith(".dart"):
                continue
            fpath = os.path.join(dirpath, fname)
            rel = os.path.relpath(fpath, ROOT)
            with open(fpath, "r", encoding="utf-8", errors="ignore") as f:
                content = f.read()

            for match in catch_pattern.finditer(content):
                start = match.start()
                line_no = content[:start].count("\n") + 1
                issues.append((
                    rel,
                    line_no,
                    "Completely empty catch block silently swallowed error without comment or log"
                ))
    return issues


def check_insecure_http() -> List[Tuple[str, int, str]]:
    """Detects insecure cleartext http:// URLs in network calls or constants.

    Reviewed opt-out: a line (or the comment line right above it) containing
    ``bug_hunter: allow-cleartext`` is skipped — reserved for deliberate
    cleartext such as the local-network PC bridge default scheme.
    """
    issues = []
    marker = "bug_hunter: allow-cleartext"
    for dirpath, _, filenames in os.walk(LIB_DIR):
        for fname in filenames:
            if not fname.endswith(".dart"):
                continue
            fpath = os.path.join(dirpath, fname)
            rel = os.path.relpath(fpath, ROOT)
            with open(fpath, "r", encoding="utf-8", errors="ignore") as f:
                lines = f.readlines()
            for line_no, line in enumerate(lines, start=1):
                if "http://" in line:
                    clean = line.strip()
                    if clean.startswith("//") or clean.startswith("/*") or clean.startswith("*"):
                        continue
                    prev = lines[line_no - 2] if line_no > 1 else ""
                    if marker in line or marker in prev:
                        continue
                    if any(safe in line for safe in SAFE_HTTP_PATTERNS):
                        continue
                    if re.search(r'[\'"]http://[^\'"]+[\'"]', line):
                        issues.append((
                            rel,
                            line_no,
                            f"Insecure plaintext HTTP endpoint detected: {line.strip()[:60]}...",
                        ))
    return issues


def check_unclosed_controllers() -> List[Tuple[str, int, str]]:
    """Detects controllers created in State classes that lack dispose calls."""
    controller_types = [
        "TextEditingController",
        "AnimationController",
        "ScrollController",
        "PageController",
        "TabController",
        "FocusNode",
    ]
    issues = []

    for dirpath, _, filenames in os.walk(LIB_DIR):
        for fname in filenames:
            if not fname.endswith(".dart"):
                continue
            fpath = os.path.join(dirpath, fname)
            rel = os.path.relpath(fpath, ROOT)
            with open(fpath, "r", encoding="utf-8", errors="ignore") as f:
                content = f.read()

            if "State<" not in content:
                continue

            for c_type in controller_types:
                # Match fields like late AnimationController _anim; or final _ctrl = ScrollController();
                pattern = rf'(?:final\s+|late\s+)?{c_type}\s+(_[a-zA-Z0-9]+)\s*='
                for match in re.finditer(pattern, content):
                    var_name = match.group(1)
                    # Check if disposed either directly or via cascade (..dispose())
                    is_disposed = (
                        re.search(rf'{re.escape(var_name)}\.dispose\(\)', content) or
                        re.search(rf'{re.escape(var_name)}[\s\S]{{1,80}}\.\.dispose\(\)', content)
                    )
                    if not is_disposed:
                        line_no = content[:match.start()].count("\n") + 1
                        issues.append((
                            rel,
                            line_no,
                            f"{c_type} '{var_name}' declared without matching .dispose() call"
                        ))

    return issues


def main():
    strict = "--strict" in sys.argv
    print("=" * 60)
    print(" 🛡️  O2-WAIFU Automated Bug Hunter & Security Scanner")
    print("=" * 60)

    unmounted = check_unmounted_setstate()
    empty_catches = check_empty_catch_blocks()
    insecure_http = check_insecure_http()
    controller_leaks = check_unclosed_controllers()

    total_issues = len(unmounted) + len(empty_catches) + len(insecure_http) + len(controller_leaks)

    print(f"\n🔍 [1/4] Unmounted setState Checks (post-await): {len(unmounted)} issue(s)")
    for rel, line, msg in unmounted[:10]:
        print(f"   ⚠️  {rel}:{line} -> {msg}")
    if len(unmounted) > 10:
        print(f"   ... and {len(unmounted) - 10} more.")

    print(f"\n🔍 [2/4] Empty Catch Block Audits: {len(empty_catches)} issue(s)")
    for rel, line, msg in empty_catches[:10]:
        print(f"   ⚠️  {rel}:{line} -> {msg}")
    if len(empty_catches) > 10:
        print(f"   ... and {len(empty_catches) - 10} more.")

    print(f"\n🔍 [3/4] Insecure HTTP Cleartext Audits: {len(insecure_http)} issue(s)")
    for rel, line, msg in insecure_http:
        print(f"   ⚠️  {rel}:{line} -> {msg}")

    print(f"\n🔍 [4/4] Controller & FocusNode Memory Leak Audits: {len(controller_leaks)} issue(s)")
    for rel, line, msg in controller_leaks:
        print(f"   ⚠️  {rel}:{line} -> {msg}")

    print("\n" + "=" * 60)
    print(f" 📊 Total Findings: {total_issues} code quality/security advisory item(s).")
    print("=" * 60)
    if strict and (len(insecure_http) > 0 or len(controller_leaks) > 0):
        sys.exit(1)
    sys.exit(0)


if __name__ == "__main__":
    main()
