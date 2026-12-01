---
name: terse-claude
description: Rewrite Claude-facing files (CLAUDE.md, .claude/ rules/skills/canon, memory) tersely without losing facts, and make sure formatters and linters skip them.
disable-model-invocation: true
argument-hint: "[path ...]"
---

# Terse rewrite of Claude-facing files

Scope: `$ARGUMENTS` if given, else all tracked Claude-facing Markdown in repo:

```sh
git ls-files | grep -E '(^|/)CLAUDE(\.local)?\.md$|(^|/)\.claude/.*\.md$|^misc/dot-claude/.*\.md$'
```

Never touch README, docs/, anything people read.

## Rewrite

- Terse fragments. No prose polish, no history git/code holds, rationale only where it changes behavior.
- Keep every path, command, flag, version, number, warning, exception, always/never rule, non-derivable fact.
- Drop restated code/config, generic advice, cross-file duplication (keep one copy, point to it).
- Leave intact: frontmatter, `@`-includes, `[[links]]`, skill argument placeholders. Skill `description` drives invocation; don't cut its trigger meaning.
- Table → list unless table is denser.
- No prettier/markdownlint on these files.

## Verify facts survived

Per file, diff old vs new (`git diff`). Enumerate old's paths, commands, flags, numbers, rules; each must appear in new or be a deliberate drop (derivable from code/config). `@`-includes and `[[links]]` still resolve.

## Lint/format exclusions

Ensure repo tooling ignores Claude files; add what's missing:

- prettier `.prettierignore`: `CLAUDE.md`, `CLAUDE.local.md`, `.claude/`
- markdownlint-cli2 `.markdownlint-cli2.jsonc` `ignores`: `**/CLAUDE.md`, `**/CLAUDE.local.md`, `**/.claude/**`. `.markdownlintignore` is v1-only; cli2 ignores it. Config read from cwd only; `~/.markdownlint-cli2.jsonc` doesn't reach repos.
- pre-commit mdformat/prettier `exclude`: `(^|/)CLAUDE(\.local)?\.md$|^\.claude/`
- Check: `prettier --file-info <f>` → `"ignored":true`; `markdownlint-cli2 <f>` → `Linting: 0 files`.

## Finish

Report per file: lines before→after, deliberate drops (one line each), config changes. Don't commit.
