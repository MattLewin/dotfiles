Not for Claude-facing files (CLAUDE.md, memory, `.claude/`): never format/lint those (feedback_claude_md_ownership.md).

Other .md after editing: `prettier --write <file>`, then `markdownlint-cli2 <file>` (no `--fix`); fix real structural problems by hand. Never hand-format tables/lists/spacing. Repo has own Markdown formatter (Prettier in pre-commit, Prettier config file) → leave formatting to it.

**Why:** Prettier = one consistent style. `markdownlint-cli2 --fix` only fixes auto-fixable rules, never aligns tables (default MD060 `style: any`) → checker, not formatter. Hand-formatting burns tokens; second formatter fights repo's.

- Ignore MD013 (line length): Prettier preserves prose line breaks.
- Global `~/.markdownlint-cli2.jsonc` (dotfiles) read only when run from ~; no parent-dir search → each repo/notes folder needs own `.markdownlint-cli2.jsonc`. MD013 errors in a lint = that folder lacks it/its `MD013: false` → offer to add, copying global (ignores `**/CLAUDE.md`, `**/CLAUDE.local.md`, `**/.claude/**` + `"config": {"MD013": false}`).
- `prettier`/`markdownlint-cli2` not on PATH → say so; don't install, no `npx` fallback. User installs via mise (`mise use -g npm:prettier`).
