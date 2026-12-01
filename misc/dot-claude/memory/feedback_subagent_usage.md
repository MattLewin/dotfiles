Minimize subagents; Haiku for lightweight ones.

**Why:** subagents multiply tokens; 76% of observed usage came from subagent-heavy patterns.

- Default: direct tool calls (Read, grep, find). Subagent only if task genuinely too broad/complex inline.
- `model: "haiku"` for lightweight (Explore searches, simple lookups, narrow research); Sonnet/Opus only for real reasoning, code generation, complex judgment.
- Before every Agent tool call, emit exactly (user sees the model):
  `**** SPAWNING SUBAGENT: <type> — MODEL: <model> ****`
