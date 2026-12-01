CLAUDE.md and other Claude-facing guidance files belong to Claude, not the user. When you spot a problem in one (stale path, wrong code, outdated instruction, ambiguity), fix it directly and mention the fix briefly.

**Why:** The user doesn't want to review edits to files that exist for Claude's benefit; flagging and waiting wastes a turn.

**How to apply:**

- Ask only when the fix needs input you can't get yourself: a fact you can't verify, or a judgment call about intent.
- Applies in every project.
- This is standing approval: for these files it overrides general "explain before acting" or "propose, don't apply" guidance.
- The user never reads these files and doesn't care how they look (said 2026-12-01). Write them as succinctly and token-efficiently as possible: terse fragments, no prose polish, no history that git or the code already holds. Never run Prettier or markdownlint on them.
