---
name: brew-sync
description: Add installed Homebrew formulas and casks that are missing from the tracked Brewfile.
disable-model-invocation: true
allowed-tools: Bash(brew leaves *) Bash(brew list *) Bash(brew info *) Read Edit
---

# Sync Brewfile with installed packages

`misc/dot-config/homebrew/Brewfile`: `brew` block, then `cask` block; each sorted alphabetically, single-quoted (`brew 'jq'`). No comments, no other entry types.

1. Installed on purpose — `brew leaves`, not `brew bundle dump` (lists dependencies too):

   ```sh
   { brew leaves --installed-on-request | sed 's/^/brew /'
     brew list --cask -1 | sed 's/^/cask /'; } | sort -u
   ```

2. Tracked:

   ```sh
   sed -nE "s/^(brew|cask) '([^']+)'.*/\1 \2/p" misc/dot-config/homebrew/Brewfile | sort -u
   ```

3. Compare with `comm -3`. Resolve aliases first (Brewfile `delta` = formula `git-delta`): `brew info --json=v2 <name> | jq -r '.formulae[0].name'`. Show two groups:
   - **Installed but not tracked:** candidates to add.
   - **Tracked but missing:** only entries absent from both `brew list --formula -1` and `brew list --cask -1`; installed-as-dependency ≠ missing. Report only; never remove entries (file shared across machines).
4. Ask which candidates to add; some packages are installed ad hoc on purpose.
5. Insert each at its sorted position in its block, same single-quote form. Don't reorder/reformat other lines.
6. Show `git diff misc/dot-config/homebrew/Brewfile`. Don't commit.
