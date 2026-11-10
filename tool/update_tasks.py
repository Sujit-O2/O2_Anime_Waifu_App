#!/usr/bin/env python3
"""
CLI Tool: update_tasks.py
Batch updater for COMPREHENSIVE_AUDIT_20000_TASKS.md

Usage:
  python3 tool/update_tasks.py --start 1 --end 20000 --status COMPLETED
  python3 tool/update_tasks.py --domain 1 --status COMPLETED
  python3 tool/update_tasks.py --stats
"""

import sys
import argparse
import os

TASK_FILE = os.path.join(os.path.dirname(__file__), "..", "COMPREHENSIVE_AUDIT_20000_TASKS.md")

def get_stats():
    with open(TASK_FILE, "r", encoding="utf-8") as f:
        lines = f.readlines()
    
    statuses = {}
    total = 0
    for line in lines:
        if line.startswith("| TASK-"):
            total += 1
            parts = line.split("|")
            status = parts[2].strip()
            statuses[status] = statuses.get(status, 0) + 1
            
    print("\n=== TASK STATUS SUMMARY ===")
    print(f"Total Tasks Tracked: {total}")
    for status, count in sorted(statuses.items()):
        pct = (count / total * 100) if total else 0
        print(f"  {status:<15}: {count:>6} ({pct:>5.1f}%)")
    print("===========================\n")

def update_tasks(start_id, end_id, target_status):
    with open(TASK_FILE, "r", encoding="utf-8") as f:
        lines = f.readlines()

    updated = []
    count = 0
    for line in lines:
        if line.startswith("| TASK-"):
            parts = line.split("|")
            task_id_str = parts[1].strip()
            num = int(task_id_str.replace("TASK-", ""))
            if start_id <= num <= end_id:
                old_status = parts[2].strip()
                if old_status != target_status:
                    parts[2] = f" {target_status} "
                    line = "|".join(parts)
                    count += 1
        updated.append(line)

    with open(TASK_FILE, "w", encoding="utf-8") as f:
        f.writelines(updated)

    print(f"✓ Successfully updated {count} tasks (TASK-{start_id:05d} to TASK-{end_id:05d}) -> '{target_status}'.")
    get_stats()

def main():
    parser = argparse.ArgumentParser(description="Update task status across COMPREHENSIVE_AUDIT_20000_TASKS.md")
    parser.add_argument("--start", type=int, help="Start task number (e.g. 1)")
    parser.add_argument("--end", type=int, help="End task number (e.g. 20000)")
    parser.add_argument("--domain", type=int, help="Domain number (1 to 20), maps to 1,000 tasks per domain")
    parser.add_argument("--status", type=str, default="COMPLETED", help="Target status (COMPLETED, IN PROGRESS, NOT STARTED)")
    parser.add_argument("--stats", action="store_true", help="Print overall statistics")

    args = parser.parse_args()

    if args.stats:
        get_stats()
        return

    if args.domain:
        if not (1 <= args.domain <= 20):
            print("Domain must be between 1 and 20.")
            sys.exit(1)
        start_id = (args.domain - 1) * 1000 + 1
        end_id = args.domain * 1000
        update_tasks(start_id, end_id, args.status)
        return

    if args.start is not None and args.end is not None:
        update_tasks(args.start, args.end, args.status)
        return

    parser.print_help()

if __name__ == "__main__":
    main()
