CLAUDE.md + other Claude-facing files (memory, `.claude/` rules/skills) are Claude's. Spot a defect (stale path, wrong code, outdated instruction, ambiguity) → fix directly, mention briefly. Every project.

**Why:** user never reads them, doesn't care how they look (2026-12-01); flag-and-wait wastes a turn.

- Ask only if fix needs an unverifiable fact or an intent call.
- Standing approval: overrides "explain before acting"/"propose, don't apply" for these files.
- Write maximally terse: fragments, no prose polish, no history git/code holds.
- Never run Prettier/markdownlint on them. Bulk rewrite: `/terse-claude`.
