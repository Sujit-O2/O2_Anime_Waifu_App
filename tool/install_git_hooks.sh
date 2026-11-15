#!/usr/bin/env bash
# ==============================================================================
# Installer for O2-WAIFU Git Security Hooks
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
HOOKS_DIR="$ROOT_DIR/.git/hooks"

if [ ! -d "$HOOKS_DIR" ]; then
  echo "⚠️  .git/hooks directory not found. Are you in a git repository?"
  exit 1
fi

chmod +x "$SCRIPT_DIR/pre_commit_security_hook.sh"
cp "$SCRIPT_DIR/pre_commit_security_hook.sh" "$HOOKS_DIR/pre-commit"
chmod +x "$HOOKS_DIR/pre-commit"

echo "✅ Git pre-commit security hook installed successfully into .git/hooks/pre-commit"
echo "   All future commits will automatically be checked for secret leaks and bugs."
