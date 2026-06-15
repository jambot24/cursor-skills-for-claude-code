#!/bin/bash
# .claude/hooks/guard-sensitive-writes.sh
#
# PreToolUse hook (matcher: "Write|Edit"). Denies writes to secret files and to
# paths outside the project root. Requires: jq.

set -euo pipefail

INPUT=$(cat)
FILE_PATH=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // empty')
PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$PWD}"

deny() {
  jq -n --arg reason "$1" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: $reason
    }
  }'
  exit 0
}

# Empty path: let normal flow handle it.
[ -z "$FILE_PATH" ] && exit 0

# Deny secret/credential files by name pattern.
case "$(basename "$FILE_PATH")" in
  .env|.env.*|*.pem|id_rsa|id_rsa.*|*.key|credentials|.npmrc)
    deny "Blocked by cursor-guardrails: writing to a secrets/credential file ('$FILE_PATH') is not allowed."
    ;;
esac

# Resolve to an absolute path and confirm it stays inside the project root.
case "$FILE_PATH" in
  /*) ABS="$FILE_PATH" ;;
  *)  ABS="$PROJECT_DIR/$FILE_PATH" ;;
esac

# Normalize ../ segments without requiring the file to exist.
NORM=$(cd "$(dirname "$ABS")" 2>/dev/null && printf '%s/%s' "$(pwd -P)" "$(basename "$ABS")" || printf '%s' "$ABS")

case "$NORM" in
  "$PROJECT_DIR"/*|"$PROJECT_DIR") : ;;  # inside project: ok
  *) deny "Blocked by cursor-guardrails: write target ('$FILE_PATH') resolves outside the project root." ;;
esac

exit 0
