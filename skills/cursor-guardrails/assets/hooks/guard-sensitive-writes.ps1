# guard-sensitive-writes.ps1
#
# PreToolUse hook (matcher: "Write|Edit"). Denies writes to secret/credential
# files and to paths outside the project root. No external dependencies.
# Windows PowerShell 5.1+ and PowerShell 7+.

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
    $filePath = [string]$payload.tool_input.file_path
} catch {
    exit 0
}

if ([string]::IsNullOrWhiteSpace($filePath)) { exit 0 }

$leaf = Split-Path -Leaf $filePath

# Deny secret/credential files by name.
$secretPatterns = @(
    '^\.env$', '^\.env\..*', '.*\.pem$', '^id_rsa$', '^id_rsa\..*',
    '.*\.key$', '^credentials$', '^\.npmrc$'
)
foreach ($sp in $secretPatterns) {
    if ([regex]::IsMatch($leaf, $sp, 'IgnoreCase')) {
        Deny "Blocked by cursor-guardrails: writing to a secrets/credential file ('$filePath') is not allowed."
    }
}

# Resolve to an absolute path and confirm it stays inside the project root.
$projectDir = $env:CLAUDE_PROJECT_DIR
if ([string]::IsNullOrWhiteSpace($projectDir)) { $projectDir = (Get-Location).Path }

try {
    if ([System.IO.Path]::IsPathRooted($filePath)) {
        $abs = [System.IO.Path]::GetFullPath($filePath)
    } else {
        $abs = [System.IO.Path]::GetFullPath((Join-Path $projectDir $filePath))
    }
    $root = [System.IO.Path]::GetFullPath($projectDir)
} catch {
    exit 0
}

$sep      = [System.IO.Path]::DirectorySeparatorChar
$rootNorm = $root.TrimEnd('\', '/')
$cmp      = [System.StringComparison]::OrdinalIgnoreCase

$inside = $abs.Equals($rootNorm, $cmp) -or $abs.StartsWith($rootNorm + $sep, $cmp)
if (-not $inside) {
    Deny "Blocked by cursor-guardrails: write target ('$filePath') resolves outside the project root."
}

exit 0
