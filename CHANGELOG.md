# Changelog

All notable changes to this project are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/), and this project adheres to
semantic versioning.

## [0.1.0] - 2026-06-15

### Added
- `cursor-plan` — plan-first workflow that persists a committable plan artifact.
- `cursor-review` — severity-tagged review with an MSP/professional-services
  overlay on top of native `/review` and `/security-review`.
- `cursor-docs` — local, versioned documentation cache with a manifest.
- `cursor-guardrails` — CLAUDE.md baseline, permission allowlist, and two
  `PreToolUse` enforcement hooks (dangerous-command and sensitive-write
  blocking), with shellcheck-clean, unit-tested hook scripts.
- `install.sh` installer (personal or project scope).
- CI workflow: shell linting, JSON validation, and skill frontmatter checks.
