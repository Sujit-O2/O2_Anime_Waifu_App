#!/usr/bin/env python3
"""FEAT-DEV-003 — Play Store size budget monitor.

Reports the current asset payload size (assets/ + android res) against a
budget, and can diff against a base revision to fail CI when a PR grows
the compressed payload by more than the allowed percentage (default 5%).

Usage:
  python3 tool/check_size_budget.py                 # report current size
  python3 tool/check_size_budget.py --budget-mb 60  # fail over budget
  python3 tool/check_size_budget.py --base origin/main --max-growth 5
      # fail if size grew >5% vs base (git worktree diff of tracked files)

Exit codes: 0 ok, 1 over budget / growth exceeded / error.
"""
import argparse
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def dir_size(path):
    total = 0
    for dirpath, _, files in os.walk(path):
        for f in files:
            try:
                total += os.path.getsize(os.path.join(dirpath, f))
            except OSError:
                pass
    return total


def current_size():
    parts = {}
    assets = os.path.join(ROOT, "assets")
    parts["assets"] = dir_size(assets)
    android_res = os.path.join(ROOT, "android", "app", "src", "main", "res")
    if os.path.isdir(android_res):
        parts["android_res"] = dir_size(android_res)
    dex_hint = 0
    parts["dex_estimate"] = dex_hint
    return parts


def base_size(base):
    """Size of tracked files at `base` revision (assets/ + android res)."""
    out = subprocess.run(
        ["git", "-C", ROOT, "ls-tree", "-r", "--long", base, "--", "assets", "android"],
        capture_output=True, text=True)
    if out.returncode != 0:
        raise RuntimeError(f"git ls-tree failed: {out.stderr.strip()}")
    total = 0
    for line in out.stdout.splitlines():
        # <mode> <type> <sha> <size>\t<path>
        try:
            meta, path = line.split("\t", 1)
            size = int(meta.split()[3])
        except (ValueError, IndexError):
            continue
        if path.startswith("assets/") or "/res/" in path:
            total += size
    return total


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--budget-mb", type=float, default=120.0)
    ap.add_argument("--base", default=None)
    ap.add_argument("--max-growth", type=float, default=5.0)
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args()

    parts = current_size()
    total = sum(parts.values())
    report = {
        "total_mb": round(total / 1e6, 2),
        "parts_mb": {k: round(v / 1e6, 2) for k, v in parts.items()},
        "budget_mb": args.budget_mb,
    }
    ok = total <= args.budget_mb * 1e6

    if args.base:
        grown = total - base_size(args.base)
        pct = (grown / max(base_size(args.base), 1)) * 100
        report["growth_pct_vs_base"] = round(pct, 2)
        if pct > args.max_growth:
            ok = False

    if args.json:
        print(json.dumps(report, indent=2))
    else:
        print(f"Asset payload: {report['total_mb']} MB "
              f"(budget {args.budget_mb} MB) — {parts}")
        if "growth_pct_vs_base" in report:
            print(f"Growth vs {args.base}: {report['growth_pct_vs_base']}% "
                  f"(max {args.max_growth}%)")
        print("OK" if ok else "OVER BUDGET")
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
