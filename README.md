# Cursor Skills for Claude Code

A small set of [Claude Code](https://docs.claude.com/en/docs/claude-code/overview)
skills that bring Cursor's most useful ergonomics to the CLI — without
duplicating what Claude Code already does natively.

Each is a standard Claude Code skill (`SKILL.md`). The guardrails skill also
bundles config templates and `PreToolUse` hook scripts.

## Skills

| Skill | Invoke | Cursor analog | What it adds |
|-------|--------|---------------|--------------|
| [Cursor Plan](skills/cursor-plan/SKILL.md) | `/cursor-plan` | Plan Mode | Persists a committable `.claude/plans/<date>-<slug>.md` plan before editing |
| [Cursor Review](skills/cursor-review/SKILL.md) | `/cursor-review` | Bugbot / Find Issues | MSP/professional-services review overlay (secrets, PII/privilege, least privilege, blast radius) on top of `/review` and `/security-review` |
| [Cursor Docs](skills/cursor-docs/SKILL.md) | `/cursor-docs` | `@Docs` | Caches external docs locally as versioned Markdown with a manifest |
| [Cursor Guardrails](skills/cursor-guardrails/SKILL.md) | `/cursor-guardrails` | Rules + Auto-Run safety | CLAUDE.md baseline + permission allowlist + hooks that hard-block dangerous commands and sensitive writes |

## Requirements

- Claude Code (any recent version)
- For the Cursor Guardrails hooks only:
  - macOS / Linux: `jq` (used by the `.sh` hooks)
  - Windows: nothing extra — the `.ps1` hooks use built-in PowerShell, no `jq`
    or Git Bash required

## Install

Clone, then run the installer:

```bash
git clone <your-fork-url> cursor-skills-for-claude-code
cd cursor-skills-for-claude-code
./install.sh            # installs to ~/.claude/skills (all projects)
./install.sh --project  # installs to ./.claude/skills (current repo only)
```

Or copy manually:

```bash
cp -R skills/* ~/.claude/skills/
```

Skills are auto-discovered. Confirm in a new Claude Code session with the skills
menu. Invoke a skill explicitly with its slash command (e.g. `/cursor-plan`), or
let it trigger automatically when its description matches the task.

### Guardrails: extra step

`cursor-guardrails` ships hooks for both platforms. Use the settings template
that matches the machine: `settings.json.template` (macOS/Linux, `.sh` hooks) or
`settings.windows.json.template` (Windows, `.ps1` hooks). On macOS/Linux, make
the bash hooks executable after copying them into `.claude/hooks/`:

```bash
chmod +x .claude/hooks/*.sh
```

Windows needs no execute bit. The denylist patterns and the permission allowlist
are intentionally conservative defaults. **Tune them per repo before relying on
them** — the permission allowlist in `settings.json` is the primary control; the
hooks are a backstop, not a guarantee.

## What this intentionally does NOT replicate

These Cursor features are already native to Claude Code, or are server-side
infrastructure that cannot be expressed as a skill:

- Agent loop, inline edit, terminal feedback loop
- Checkpoints / rewind (`/rewind`, double-`Esc`)
- MCP, permission modes
- Tab / Fusion autocompletion
- The codebase embedding index and the separate apply model

## Layout

```
.
├── skills/
│   ├── cursor-plan/SKILL.md
│   ├── cursor-review/SKILL.md
│   ├── cursor-docs/SKILL.md
│   └── cursor-guardrails/
│       ├── SKILL.md
│       └── assets/
│           ├── CLAUDE.md.template
│           ├── settings.json.template          # macOS/Linux (.sh hooks)
│           ├── settings.windows.json.template  # Windows (.ps1 hooks)
│           └── hooks/
│               ├── block-dangerous-bash.sh
│               ├── block-dangerous-bash.ps1
│               ├── guard-sensitive-writes.sh
│               └── guard-sensitive-writes.ps1
├── install.sh
├── .github/workflows/ci.yml
└── ...
```

## License

MIT. See [LICENSE](LICENSE).
