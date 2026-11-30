Change existing files with the Edit tool, not `sed -i`, `awk`, `echo >>` or other shell rewrites, even where the harness says shell edits are allowed.

**Why:** The user asked for it (2026-11-27) after Claude updated CLAUDE.md and a memory index with `sed` and `echo >>`. Edit shows a reviewable diff, and shell rewrites can fail silently or hit the sandbox.

**How to apply:**

- Use Edit for changes to existing files and Write for new files or full rewrites. Read the file first if the tool requires it.
- Appending to a file counts as editing it: use Edit, not a heredoc `>>`.
- Shell commands stay fine for reading, searching and running tools (e.g. `prettier --write`, the project's own CLIs that rewrite their data files).
