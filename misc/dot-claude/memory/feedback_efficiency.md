Every session.

**Why:** quota for hard work, not overhead.

- Targeted reads: `offset`/`limit` when only part needed; whole large file only if task needs it.
- Don't re-read files already in context and unchanged.
- One tight `grep -n`/`find` with file-type filters over speculative reads or broad greps.
- User likely knows a path → ask, don't hunt.
- Proportional effort: small question → few tool calls, straight to likely file.
- Task lists only for genuinely multi-step work.
- Suggest `/compact` when long session finishes a major task.
- Suggest fresh session when long conversation shifts to unrelated task.
