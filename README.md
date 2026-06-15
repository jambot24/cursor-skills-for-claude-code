# Cursor Skills for Claude Code

A small set of [Claude Code](https://docs.claude.com/en/docs/claude-code/overview)
skills that bring Cursor's most useful ergonomics to the CLI — without
duplicating what Claude Code already does natively.

Each is a standard Claude Code skill (`SKILL.md`). The guardrails skill also
bundles config templates and `PreToolUse` hook scripts.

## Philosophy

Cursor and Claude Code overlap heavily, but a few Cursor workflows have no
first-class equivalent on the CLI. Rather than reimplement Cursor's
infrastructure (its embedding index, apply model, or server-side crawlers),
these skills reproduce the *ergonomic* — usually by turning an ephemeral,
in-editor experience into a **committable artifact** that lives in the repo and
survives in version control:

- Plan Mode → a plan file you can review in a PR.
- `@Docs` → a local Markdown docs cache with a manifest.
- Rules + Auto-Run safety → a `CLAUDE.md` baseline, a permission allowlist, and
  hooks that actually enforce.

Everything here is plain Markdown and a couple of shell/PowerShell scripts — no
build step, no runtime, nothing to keep running.

## Skills

| Skill | Invoke | Cursor analog | What it adds |
|-------|--------|---------------|--------------|
| [Cursor Plan](skills/cursor-plan/SKILL.md) | `/cursor-plan` | Plan Mode | Persists a committable `.claude/plans/<date>-<slug>.md` plan before editing |
| [Cursor Review](skills/cursor-review/SKILL.md) | `/cursor-review` | Bugbot / Find Issues | MSP/professional-services review overlay (secrets, PII/privilege, least privilege, blast radius) on top of `/review` and `/security-review` |
| [Cursor Docs](skills/cursor-docs/SKILL.md) | `/cursor-docs` | `@Docs` | Caches external docs locally as versioned Markdown with a manifest |
| [Cursor Guardrails](skills/cursor-guardrails/SKILL.md) | `/cursor-guardrails` | Rules + Auto-Run safety | CLAUDE.md baseline + permission allowlist + hooks that hard-block dangerous commands and sensitive writes |

Skills are auto-discovered and trigger two ways: explicitly via their slash
command (`/cursor-plan`), or automatically when a request matches the skill's
`description`. The descriptions are written to fire on intent — e.g. "plan this
out" surfaces `cursor-plan`, "review my changes" surfaces `cursor-review` —
so in practice you rarely type the slash command.

### Cursor Plan — `/cursor-plan`

A persistent, reviewable analog to Cursor's Plan Mode. Claude Code's native plan
mode is ephemeral; this skill produces a **committed plan artifact** the team
can review before any code is touched.

It works read-only first (no edits during investigation), maps every affected
file with exact `path:line` citations, then writes a structured plan to
`.claude/plans/<YYYY-MM-DD>-<slug>.md` with goal, affected files, approach,
ordered steps, risks/rollback, out-of-scope, and verification commands. It then
stops and waits for your approval before implementing — and updates the plan in
place (noting deviations) as it executes.

Reach for it on multi-file refactors, migrations, and features — anywhere
getting the approach wrong is expensive to unwind. Skip it for one-line fixes.

```
/cursor-plan migrate the billing worker off the deprecated Stripe balance API
```

### Cursor Review — `/cursor-review`

A Bugbot-style review pass. It does not replace the built-in `/review` and
`/security-review` — it runs their general checks (correctness, edge cases,
error handling, performance, readability, tests) **and** layers an overlay tuned
for supporting law firms and professional-services clients:

- **Secrets** — any credential/token/key/connection string committed or logged (hard fail).
- **Client / PII data** — sensitive or privileged data leaking to logs, telemetry, temp files, or third parties.
- **Least privilege** — over-broad IAM/M365/AD scopes, wildcard permissions, over-privileged service accounts.
- **Input validation, supply chain, error handling, idempotency, PowerShell safety, and blast radius.**

Findings come back severity-tagged (Critical → Nit) with `path:line` and a
concrete fix, ending in a one-line verdict: **Block**, **Approve with required
changes**, or **Approve**. It reads the actual changed code rather than
reviewing from a diff summary, and is instructed not to invent issues to seem
thorough.

```
/cursor-review            # defaults to staged + unstaged changes
/cursor-review main..HEAD # review the whole branch against main
```

### Cursor Docs — `/cursor-docs`

A local, versioned analog to Cursor's `@Docs`. Instead of a server-side crawler
and vector index, it caches authoritative documentation as Markdown in the repo,
where it is reviewable, diffable, and free to re-read.

It resolves the source (preferring first-party docs — vendor sites, Microsoft
Learn, RFCs — over aggregators), fetches the relevant pages, strips
navigation/boilerplate while keeping prose/code/tables, and writes them under:

```
docs/
  <source-slug>/
    _index.md     # manifest: source URLs, fetch date (ISO 8601), version
    <page>.md     # one file per page/section
```

Once a library is cached, the skill consults `docs/<source-slug>/*.md` **before**
answering questions about it, quoting the cache rather than relying on memory.
The manifest's fetch date drives staleness: caches older than ~90 days (or any
fast-moving API) prompt a re-fetch rather than being silently trusted.

```
/cursor-docs add the Microsoft Graph subscriptions API
/cursor-docs cache https://docs.stripe.com/api/balance_transactions
```

### Cursor Guardrails — `/cursor-guardrails`

The steering analog to Cursor's Rules + Auto-Run safety, built on the three
Claude Code mechanisms that matter, in increasing order of strength:

1. **CLAUDE.md** — guidance Claude reads every session. Advisory only.
2. **Permissions** (`settings.json`) — an allow/ask/deny policy applied before tools run.
3. **PreToolUse hooks** — deterministic scripts that **hard-block** a tool call regardless of what the model decides. This is the only real enforcement layer.

> Rules and memory *steer*; hooks *enforce*. For anything that must never happen
> (secret exfiltration, destructive commands), use a hook.

Running the skill sets up (or audits) all three in a target repo from the
bundled `assets/` templates: a `CLAUDE.md` baseline, a conservative permission
allowlist (safe reads/inspects allowed, destructive operations routed to `ask`,
secret files denied), and two enforcement hooks:

- **`block-dangerous-bash`** — `PreToolUse` on `Bash`; denies destructive and exfiltration patterns.
- **`guard-sensitive-writes`** — `PreToolUse` on `Write`/`Edit`; denies writes to `.env`, credential files, and paths outside the project.

Hooks ship for both platforms (`.sh` for macOS/Linux, `.ps1` for Windows) — see
[Platform support](#platform-support) below. A hook blocks by emitting a `deny`
decision; importantly, **a hook decision can only tighten, never loosen** an
existing permission rule.

```
/cursor-guardrails lock down this repo before I let it auto-run anything
```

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

After installing, verify the hooks actually fire by asking Claude Code to
attempt a denied action on a scratch path (e.g. `rm -rf` on macOS/Linux, or
`Remove-Item -Recurse -Force` on Windows) and confirming it is blocked with the
hook's reason.

## Platform support

The guardrails enforcement layer is cross-platform. Pick the pair of hooks (and
the matching settings template) for the machine — the scripts are independent,
so a mixed team can commit all four and each settings file references only its
own.

| | macOS / Linux | Windows |
|---|---|---|
| Hooks | `*.sh` (bash) | `*.ps1` (PowerShell) |
| Dependency | `jq` | none (built-in PowerShell) |
| Settings template | `settings.json.template` | `settings.windows.json.template` |
| Invoked via | direct script path | `powershell -ExecutionPolicy Bypass -File` |
| Execute bit | `chmod +x` required | not needed |

The Windows command hook additionally covers Windows/PowerShell destructive
patterns: `Remove-Item -Recurse -Force`, `rd /s`, `del /f /s /q`, `format`, and
`irm | iex` download-and-execute.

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

## Development

Contributions follow [CONTRIBUTING.md](CONTRIBUTING.md): one skill per directory
under `skills/`, each with a `SKILL.md` whose frontmatter has at least `name`
and `description` (the `description` is the trigger — be specific about both
what the skill does and when to use it). Keep `SKILL.md` focused; move long
reference material and templates into the skill's `assets/`.

CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) runs on every push
and PR. Run the same checks locally before opening a PR:

```bash
shellcheck install.sh skills/cursor-guardrails/assets/hooks/*.sh
bash -n install.sh skills/cursor-guardrails/assets/hooks/*.sh
jq empty skills/cursor-guardrails/assets/settings.json.template
jq empty skills/cursor-guardrails/assets/settings.windows.json.template
```

CI additionally parses the PowerShell hooks (`pwsh`) and checks that every
`SKILL.md` has `name:` and `description:` frontmatter.

See [CHANGELOG.md](CHANGELOG.md) for version history (currently `v0.2.0`).

## License

MIT. See [LICENSE](LICENSE).
