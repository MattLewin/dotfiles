# CLAUDE.md

Personal dotfiles, GNU Stow. `dot-` prefix → `.` in `$HOME` (`zsh/dot-zshrc` → `~/.zshrc`) via Makefile's `--dotfiles` (no `.stowrc`). Top-level dir = package: `bash`, `git`, `misc`, `tmux`, `zsh`, + `macOS` on Darwin.

## Commands

- `make`: full install (Homebrew, Antidote, stow, mise tools, launch agents, githooks)
- `make dotfiles`: restow all; safe to re-run
- `make bootstrap-local`: create local override files (not in default `make`)
- `brew bundle`: install Homebrew packages
- `make lint`: shellcheck, shfmt, zsh -n, fish -n, jq, plutil, markdownlint, stow -n
- `make test`: `tests/*_test.zsh`, stubbed; installs/upgrades nothing

## Layout

- `zsh/dot-zsh/`: modular zsh loaded by `.zshrc`. Load order, plugins, Oh My Zsh → Antidote map: `zsh/README.md`.
  - `plugins_builder.zsh`: Antidote (`~/.antidote/`) plugin list built from installed commands (e.g. aws plugin only if `aws` on PATH). Syntax highlighting loads last.
  - `config.d/<os>.zsh`: sourced by `$OS` name. Only `darwin.zsh` exists; Linux machines run fish, not zsh.
  - `aliases.zsh`, `paths.zsh`, `variables.zsh`, `fzf.zsh`.
- `misc/dot-config/homebrew/Brewfile`: single Brewfile, formulas + casks, no per-OS split.
- `misc/dot-config/nvim/init.lua`: lazy.nvim; plugins self-update on launch ≤1/day, so `update-all` skips them.
- `install_scripts/`: bootstrap scripts for Makefile targets.
- `launch_agents/`: macOS-only, SSH key management.
- Platform branching: Makefile on `$(UNAME)` (Darwin/Linux); zsh via `config.d/`.

## Local overrides (untracked)

- `~/.config/dotfiles/local.zsh`: zsh overrides, sourced last in `.zshrc`. Machine-specific settings go here, not in repo.
- `~/.config/dotfiles/api_tokens.zsh`: API credentials, sourced by `variables.zsh`, mode 600.
- `~/.gitconfig.local`: optional machine-wide git settings. Identity normally per repo; `user.useConfigOnly` blocks guessing.
- Templates: `misc/dot-config/dotfiles/local.zsh.example`, `git/dot-gitconfig.local.example`.

## Folding

Stow folds a package dir into one symlink when target dir doesn't exist → tools writing there write into the working tree.

- Folded: `~/.zsh` (hence `zsh/dot-zsh/completions/` in `.gitignore`); `~/.claude/hooks`, `~/.claude/mods`, `~/.claude/memory` on purpose.
- Unfolded (real dirs, each already exists): `~/.config` and every dir under it, per-file links, so untracked `gh/hosts.yml`, `op/config`, `creds/wdplay`, `1Password/` stay outside tree; `~/.claude/skills`, one link per skill dir.
- To unfold: create dir, move package's files back under it, `make dotfiles`.

## Adding configs

1. File in package dir with `dot-` prefix; `make dotfiles`.
2. Homebrew packages → Brewfile, except these → `misc/dot-config/mise/config.toml`:
   - npm packages (`pyright`, `markdownlint-cli2`): keeps Homebrew from pulling a second Node beside mise's.
   - Shell tools shared with Linux/Windows (`fzf`, `starship`, `zoxide`). Shell init must `mise activate` (or have shims on `PATH`) before checking for them; `.bashrc`, `config.fish` activate mise first.
   - `yt-dlp` via `pypi:` backend (installs with uv); tracked, `mise upgrade` updates it.
3. Python: uv-managed, not mise. `uv python install --default` → `python`/`python3` in `~/.local/bin`; other Python CLIs via `uv tool install` (untracked). Homebrew Python kept only as formula dependency; `paths.zsh` puts `~/.local/bin` ahead of Homebrew so uv's `python3` wins.
   - Exception: `~/src` projects (e.g. `gen-yt-subtitles`, `discord-timestamp`) pin `python = "3.x"` in own `.mise.toml`; their `.venv`s link into `~/.local/share/mise/installs/python/`. Never `mise uninstall python` without `find ~/src -maxdepth 2 -name .mise.toml` first.
   - mise upgrades `3.x` in place (same path, new patch) → virtualenv's interpreter cache goes stale; pre-commit hook env install fails `virtualenv python version did not match created version`. Fix: delete matching entry in `~/Library/Application Support/virtualenv/py_info/` (cache, rebuilt on demand).
   - `python3.14` shim warning from `uv python list`: harmless.

## Claude Code config (`misc/dot-claude/` → `~/.claude`)

Tracked:

- `CLAUDE.md`, `keybindings.json`, `statusline.sh`.
- `hooks/block-bash.sh`: global PreToolUse hook, blocks bare `pip`/`pipx`.
- `hooks/episodes-bash.sh`: Episodes project's PreToolUse(Bash) hook (registered in `/Volumes/Sharing/Episodes/.claude/settings.local.json`); refuses shell forms that always prompt.
- `mods/<name>/`: local hook plugins, loaded by `CLAUDE_CODE_PLUGIN_DIRS` in `settings.json` `env` (one path per mod, `:`-separated). Engine-written `.claude-plugin/types/` gitignored.
- `skills/<name>/`: global skills (`/terse-claude`).
- `memory/*.md`: working prefs; `CLAUDE.md` `@`-includes all but `MEMORY.md`. Folded, so a new file there is already tracked; add its `@`-include + `MEMORY.md` line.
- `settings.json`: portable only — permissions, plugins, sandbox, status line, tui, notifications, `block-bash.sh` hook. macOS-only keys (`sandbox.allowNewRepositories`) fine here: ignored elsewhere.
  - `env.CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1` (strips tokens from subprocess env) forces launch into default mode; `--permission-mode auto` overridden. Hook `setMode: auto` ignored too (user tested). Shift+Tab into auto mid-session works, scrub stays. Don't add `=0` alias.

Untracked: `~/.claude/settings.local.json` (machine-local permissions, model settings); `plugins/installed_plugins.json` (runtime state: commit SHAs, absolute paths, timestamps).

## Repo-only automations

- `.claude/settings.json`: lint hook after every Edit/Write; allows `make lint`, `shellcheck`, `shfmt -d`.
- `.claude/hooks/lint-edited.sh`: `make lint` check for edited file; exit 2 returns errors to Claude. Its zsh/bash file lists mirror Makefile `ZSH_FILES`/`BASH_SCRIPTS`; update together.
- `.claude/hookify.block-no-verify.local.md`: blocks git commands that skip `githooks/pre-commit`. Hookify needs `.local.md` suffix; tracked anyway (only `.claude/*.local.json` ignored). Matches whole command string: a grep/test merely mentioning `--no-verify` is blocked too; put such strings in a script file, run the file.
- `.claude/skills/brew-sync/`: `/brew-sync` adds installed-but-untracked packages to Brewfile.
- `.claude/skills/adopt-dotfile/`: `/adopt-dotfile <path>` moves a `$HOME` file into a stow package.

## Lint & commit hooks

`githooks/pre-commit` (wired by `make githooks`; `git commit --no-verify` bypasses all):

1. `gitleaks git --staged`. Reviewed non-actionable findings → `.gitleaksignore`.
2. `make lint`. Each check skips if its tool is missing (passes without fish/markdownlint-cli2). `markdownlint-cli2` from mise; non-interactive shells reach it via shims dir `zsh/dot-zshenv` puts on `PATH`, else check silently skips.
3. `make test` (~6s). Tests needing a non-stubbed tool (`jq`, `git`, `make`, `shfmt`) print `(skipped: X not installed)` and pass; new such test → same guard, case in `tests/test_guards_test.zsh`. Runs working tree, not staged snapshot: split commits → verify each via `git archive <sha> | tar -x`, run tests there.

markdownlint: Claude-facing files excluded via `ignores` in `.markdownlint-cli2.jsonc`. cli2 reads config from cwd only (no parent search), so `~/.markdownlint-cli2.jsonc` (`misc/dot-markdownlint-cli2.jsonc`) applies only to runs from `~`.

`git clean -fdx` safe: no credentials in tree. Deletes `.claude/settings.local.json`, `zsh/dot-zsh/completions/`; both reconstructible.
