No git commands or commit-message suggestions unless user explicitly asks.

**Why:** user controls when/whether to commit; unprompted suggestions = noise.

Asked for a message → give it + exact stage/commit command:

> Suggested commit:
>
> ```
> git add path/to/file && git commit -m "Your message here"
> ```

## Scope

One concern per commit. Unrelated changes in tree (e.g. user data like an interview vs. a status/docs update) → separate commits, each with own message + command, unasked. User 2026-12-01: "combining concerns".

Follow-up tweak to same concern as an unpushed commit (refines what it added) → amend that commit (`git commit --amend --no-edit`; not HEAD → fixup), not a new one. Pushed → new commit. User 2026-12-20.

## Message content

- Only what changed: no rationale, background, verification notes, files checked and left unmodified.
- Follow repo's subject-line convention. Body (if any) = very succinct summary of functionality changes. No how-to/usage instructions, no restating what README documents. No line cap. User 2026-12-14.
- Never mention doc updates (README, CLAUDE.md, docstrings); assumed. Still stage them.
- Subject = change that matters most, even if git can't see it: real change outside tree (symlink, stow fold, local setup) with staged docs only recording it → subject names that change, not the incidental edit. Check subject matches session's main change.
- Commit = output of a skill run (e.g. `/terse-claude`) → subject names the run: "Run /terse-claude on the repo". User 2026-12-14.
- Rationale worth keeping → README/CLAUDE.md in same commit; tell user in chat.

**Why:** commit message is a fixed record of one change; rationale there is unfindable, goes stale; length buries change in `git log`.

## Attribution

`Co-Authored-By` trailer only when body has ≥3 lines; shorter body or subject-only → no trailer (it would outweigh the message). User 2026-12-05. Amending to remove a trailer: touch only the commit user names.
