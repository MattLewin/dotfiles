Change existing files with Edit (new files/full rewrites: Write), never `sed -i`, `awk`, `echo >>`, heredoc `>>` or other shell rewrites, even where harness allows shell edits. Appending = editing.

**Why:** user asked 2026-11-27 after `sed`/`echo >>` edits to CLAUDE.md + a memory index. Edit gives reviewable diff; shell rewrites fail silently or hit sandbox.

Shell fine for reading, searching, running tools (`prettier --write`, project CLIs that rewrite their own data files).
