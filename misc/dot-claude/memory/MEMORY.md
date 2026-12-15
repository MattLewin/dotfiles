# Memory Index

- [Subagents](feedback_subagent_usage.md) — minimize; Haiku for lightweight ones
- [Efficiency](feedback_efficiency.md) — targeted reads/searches, no re-reads, proportional effort, suggest /compact
- [Commits](feedback_commits.md) — no git/commit messages unless asked; one concern each; no how-to in body; trailer only with ≥3-line body
- [Response style](feedback_response_style.md) — explain before acting; no recaps; status per phase
- [Tests](feedback_test_coverage.md) — code changes ship with tests same turn
- [Markdown formatting](feedback_markdown_formatting.md) — non-Claude .md: `prettier --write` then `markdownlint-cli2`, unless repo has own formatter
- [Claude-file ownership](feedback_claude_md_ownership.md) — Claude-facing files are Claude's: fix directly, terse, never format/lint
- [uv, not pip/pipx](feedback_uv.md) — `uv pip`/`uv tool`/`uvx`; hook-enforced
- [Edit, not sed](feedback_edit_not_sed.md) — Edit/Write, never `sed -i`/`awk`/`echo >>`
- [Machines](user_machines.md) — Mac M2 Air (arm64), Unraid + Windows PC (x86_64)
- [NASty](reference_nasty.md) — Unraid box; ssh only via user's ControlMaster socket; dhcpcd -4/-6 refresh
