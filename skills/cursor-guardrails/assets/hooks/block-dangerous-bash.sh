#!/bin/bash
# .claude/hooks/block-dangerous-bash.sh
#
# PreToolUse hook (matcher: "Bash"). Reads the tool call as JSON on stdin and
# denies destructive or exfiltration-prone commands. Blocks by emitting a
# permissionDecision of "deny"; otherwise exits 0 (no decision -> normal flow).
#
# Requires: jq. This is a backstop, not a guarantee, keep the permission
# allowlist as the primary control and tune patterns per repo.

set -euo pipefail

INPUT=$(cat)
COMMAND=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty')

# Patterns to deny (extended regex). Tune for the repo.
DENY_PATTERNS=(
  'rm[[:space:]]+-rf[[:space:]]+/'        # rm -rf on absolute roots
  'rm[[:space:]]+-rf[[:space:]]+~'        # rm -rf on home
  ':\(\)\{.*\};:'                          # fork bomb
  'mkfs'                                   # filesystem format
  'dd[[:space:]]+if='                      # raw disk writes
  '>[[:space:]]*/dev/sd'                   # writing to block devices
  'curl[^|]*\|[[:space:]]*(sudo[[:space:]]+)?(ba)?sh'  # curl | sh
  'wget[^|]*\|[[:space:]]*(sudo[[:space:]]+)?(ba)?sh'  # wget | sh
  'git[[:space:]]+push[[:space:]].*--force'            # force push
  'chmod[[:space:]]+-R[[:space:]]+777'                 # world-writable recursive
)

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

for pattern in "${DENY_PATTERNS[@]}"; do
  if printf '%s' "$COMMAND" | grep -Eq "$pattern"; then
    deny "Blocked by cursor-guardrails: command matched a denied pattern ('$pattern'). Use a safer, scoped command or ask the user to run it manually."
  fi
done

# No match: allow normal permission flow to proceed.
exit 0
