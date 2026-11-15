#!/usr/bin/env bash
# ==============================================================================
# O2-WAIFU Local Pre-Commit Security & Bug Prevention Hook
# ==============================================================================
# Runs before any git commit is permitted locally:
# 1. Secret Leak Detection
# 2. Automated Bug Hunter & Memory Leak Scan
# 3. Translation Key Parity
# ==============================================================================

set -e

echo "🔍 [Pre-Commit] Running O2-WAIFU Security & Bug Checks..."

# 1. Health & Secret Leak Check
if ! python3 tool/repo_health_check.py; then
  echo "❌ [Pre-Commit Blocked] Secret leak or repository health failure detected!"
  echo "   Fix the issues reported above before committing."
  exit 1
fi

# 2. Bug Hunter Check
if ! python3 tool/bug_hunter.py; then
  echo "❌ [Pre-Commit Blocked] Bug Hunter detected critical issues!"
  exit 1
fi

echo "✅ [Pre-Commit] All security and code health checks passed! Proceeding with commit."
exit 0
