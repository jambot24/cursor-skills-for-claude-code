# Contributing

## Adding or changing a skill

- One skill per directory under `skills/`, each containing a `SKILL.md`.
- `SKILL.md` must have YAML frontmatter with at least `name` and `description`.
  The `description` is the trigger — make it specific about both what the skill
  does and when to use it.
- Keep `SKILL.md` focused (ideally under ~500 lines). Move long reference
  material or templates into the skill's own subdirectory (e.g. `assets/`).

## Shell scripts

- Hook scripts must pass `shellcheck` and `bash -n` cleanly.
- Treat hooks as a backstop. Never widen what a hook allows without review.

## Before opening a PR

Run the same checks CI runs:

```bash
shellcheck skills/**/assets/hooks/*.sh
bash -n skills/cursor-guardrails/assets/hooks/*.sh
jq empty skills/cursor-guardrails/assets/settings.json.template
```
