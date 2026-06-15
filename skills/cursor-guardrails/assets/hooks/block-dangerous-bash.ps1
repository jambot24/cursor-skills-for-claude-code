# block-dangerous-bash.ps1
#
# PreToolUse hook (matcher: "Bash"). Reads the tool call as JSON from stdin and
# denies destructive or exfiltration-prone commands. Emits a permissionDecision
# of "deny" to block; otherwise exits 0 with no output (normal permission flow).
#
# No external dependencies (no jq). Windows PowerShell 5.1+ and PowerShell 7+.
# This is a backstop, not a guarantee - keep the permission allowlist as the
# primary control and tune these patterns per repo.

$ErrorActionPreference = 'Stop'

function Deny([string]$reason) {
    $out = @{
        hookSpecificOutput = @{
            hookEventName            = 'PreToolUse'
            permissionDecision       = 'deny'
            permissionDecisionReason = $reason
        }
    }
    $out | ConvertTo-Json -Depth 5 -Compress
    exit 0
}

try {
    $raw = [Console]::In.ReadToEnd()
    if ([string]::IsNullOrWhiteSpace($raw)) { exit 0 }
    $payload = $raw | ConvertFrom-Json
    $command = [string]$payload.tool_input.command
} catch {
    # Could not parse input; defer to the normal permission system.
    exit 0
}

if ([string]::IsNullOrWhiteSpace($command)) { exit 0 }

# Denied patterns (.NET regex, matched case-insensitively). Tune per repo.
$denyPatterns = @(
    # POSIX / bash
    'rm\s+-rf\s+/',                        # rm -rf on absolute root
    'rm\s+-rf\s+~',                        # rm -rf on home
    ':\(\)\s*\{.*\}\s*;\s*:',              # fork bomb
    'mkfs',                                # filesystem format
    'dd\s+if=',                            # raw disk writes
    '>\s*/dev/sd',                         # writing to block devices
    'curl[^|]*\|\s*(sudo\s+)?(ba)?sh',     # curl | sh
    'wget[^|]*\|\s*(sudo\s+)?(ba)?sh',     # wget | sh
    'git\s+push\s+.*--force',              # force push
    'chmod\s+-R\s+777',                    # world-writable recursive
    # Windows / PowerShell / cmd
    'Remove-Item\s+.*-Recurse.*-Force',    # rm -rf equivalent
    'Remove-Item\s+.*-Force.*-Recurse',
    '\brd\s+/s\b',                         # rd /s
    '\brmdir\s+/s\b',                      # rmdir /s
    '\bdel\s+/[a-z]*[fsq]',                # del /f /s /q
    '\bformat\s+[a-z]:',                   # format C:
    '(iwr|irm|Invoke-WebRequest|Invoke-RestMethod)[^|]*\|\s*(iex|Invoke-Expression)'  # download | iex
)

foreach ($p in $denyPatterns) {
    if ([regex]::IsMatch($command, $p, 'IgnoreCase')) {
        Deny "Blocked by cursor-guardrails: command matched a denied pattern ('$p'). Use a safer, scoped command or ask the user to run it manually."
    }
}

# No match: allow the normal permission flow to proceed.
exit 0
