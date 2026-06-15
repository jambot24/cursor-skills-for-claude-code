#!/usr/bin/env bash
# install.sh - install the Cursor skills into Claude Code.
#
#   ./install.sh            install to ~/.claude/skills (all projects)
#   ./install.sh --project  install to ./.claude/skills (current repo only)

set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/skills"

TARGET="$HOME/.claude/skills"
if [ "${1:-}" = "--project" ]; then
  TARGET="$PWD/.claude/skills"
fi

if [ ! -d "$SRC_DIR" ]; then
  echo "error: skills/ directory not found next to install.sh" >&2
  exit 1
fi

mkdir -p "$TARGET"
cp -R "$SRC_DIR"/* "$TARGET"/

# Ensure guardrails hook scripts remain executable after copy.
find "$TARGET" -path '*/assets/hooks/*.sh' -exec chmod +x {} +

echo "Installed skills to: $TARGET"
echo "Installed:"
for d in "$TARGET"/cursor-*; do
  [ -d "$d" ] && echo "  - $(basename "$d")"
done
echo
echo "Open a new Claude Code session and check the skills menu to confirm."
