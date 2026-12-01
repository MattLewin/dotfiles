# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This is a personal dotfiles repository managed with **GNU Stow** (symlink manager). Stow maps files with a `dot-` prefix into the home directory as `.`-prefixed symlinks (e.g., `zsh/dot-zshrc` → `~/.zshrc`).

## Key Commands

```bash
make              # Full install: Homebrew, Antidote, stow, mise tools, launch agents
make dotfiles     # Re-stow all dotfiles (safe to re-run)
make bootstrap-local  # Create local override files (not in default `make`)
brew bundle       # Install Homebrew packages (single Brewfile)
make lint         # shellcheck, shfmt, zsh -n, fish -n, jq, plutil, markdownlint, stow -n
make test         # Run tests/*_test.zsh (stubbed; nothing is installed or upgraded)
```

Stow packages: `bash`, `git`, `misc`, `tmux`, `zsh`, plus `macOS` on Darwin

## Architecture

### Naming Convention

All files managed by stow are prefixed with `dot-` (the Makefile's `dotfiles` target passes `--dotfiles`, which maps these to `.`-prefixed files in `$HOME`; there is no `.stowrc`). The top-level directory name becomes the stow package name.

### Directory Layout

- `zsh/dot-zsh/` — Modular zsh config loaded by `.zshrc`. See `zsh/README.md` for full load order, the plugin system, and the Oh My Zsh → Antidote migration map.
  - `plugins_builder.zsh` — Dynamically builds Antidote plugin list based on installed commands
  - `config.d/darwin.zsh` — OS-specific settings, sourced by `$OS` name.
    Only `darwin.zsh` exists today; the Linux machines run fish, not zsh.
  - `aliases.zsh`, `paths.zsh`, `variables.zsh`, `fzf.zsh` — Functional modules
- `misc/dot-config/homebrew/Brewfile` — Single Brewfile (formulas + casks)
- `misc/dot-config/nvim/init.lua` — Neovim config (lazy.nvim plugin manager).
  Plugins update themselves on launch, at most once a day, so `update-all`
  leaves them alone.
- `install_scripts/` — Bootstrap scripts called by Makefile targets

### Local Overrides (Not Tracked)

Machine-specific settings live outside the repo to keep it portable:

| File                                | Purpose                                                                                                                        |
| ----------------------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `~/.config/dotfiles/local.zsh`      | Zsh overrides, sourced last in `.zshrc`                                                                                        |
| `~/.config/dotfiles/api_tokens.zsh` | API credentials, sourced by `variables.zsh` (mode 600)                                                                         |
| `~/.gitconfig.local`                | Optional machine-wide git settings. Identity (name/email) is normally set per repo, since `user.useConfigOnly` blocks guessing |

Templates exist at `misc/dot-config/dotfiles/local.zsh.example` and `git/dot-gitconfig.local.example`.

### `~/.config` and Directory Folding

`~/.config` is a real directory. Stow links each tracked file into it
individually, so untracked files there — `gh/hosts.yml`, `op/config`,
`creds/wdplay`, `1Password/` — live outside this working tree.

Stow folds a package directory into a single symlink when the target directory
does not already exist. A folded directory points at the repo, so anything a
tool writes into it lands in the working tree. `~/.zsh` is folded today, which
is why `zsh/dot-zsh/completions/` needs a `.gitignore` entry. `~/.claude/hooks`,
`~/.claude/mods` and `~/.claude/memory` are folded on purpose. Every directory
under `~/.config` is unfolded, and stays that way because each one already
exists. To unfold a folded directory: create it, move the package's files back
under it, and re-run `make dotfiles`.

### Platform Detection

- Makefile branches on `$(UNAME)` (Darwin vs Linux)
- Zsh branches via `zsh/dot-zsh/config.d/` directory — drop a `darwin.zsh` or `linux.zsh` file there
- macOS-only: launch agents in `launch_agents/` for SSH key management

### Zsh Plugin Management

Antidote is the plugin manager (`~/.antidote/`). The plugin list is built dynamically by `plugins_builder.zsh` — it checks for installed commands and only loads relevant plugins (e.g., aws plugin only if `aws` is in PATH). Syntax highlighting always loads last.

## Adding New Configs

1. Place files in the appropriate stow package directory with a `dot-` prefix
2. Run `make dotfiles` to re-stow
3. Add new Homebrew packages to `misc/dot-config/homebrew/Brewfile`. There is
   one Brewfile, holding both formulas and casks; there is no per-OS split.
   Some CLIs go in `misc/dot-config/mise/config.toml` instead:
   - npm packages (`pyright`, `markdownlint-cli2`), so Homebrew does not pull
     in a second Node alongside mise's.
   - Shell tools shared with the Linux and Windows machines (`fzf`,
     `starship`, `zoxide`), so every machine gets them the same way. Shell
     init must run `mise activate` (or have the shims on `PATH`) before it
     checks for them; `.bashrc` and `config.fish` activate mise first for
     this reason.
   - `yt-dlp`, through the `pypi:` backend, which installs it with uv.
     Listing it there keeps it tracked and lets `mise upgrade` update it.

   Python is uv-managed, not mise-managed:
   `uv python install --default` puts `python`/`python3` in `~/.local/bin`, and
   other Python CLIs come from `uv tool install` (untracked). Homebrew's Python stays installed
   only as a dependency of other formulas; `paths.zsh` puts `~/.local/bin`
   ahead of Homebrew so uv's `python3` wins.
   The exception is per-project pins: projects under `~/src` (e.g.
   `gen-yt-subtitles`, `discord-timestamp`) set `python = "3.x"` in their own
   `.mise.toml`, and their `.venv`s link into
   `~/.local/share/mise/installs/python/`. Never run `mise uninstall python`
   without checking `find ~/src -maxdepth 2 -name .mise.toml` first. The
   `python3.14` shim warning from `uv python list` is harmless noise.

4. Machine-specific settings belong in `~/.config/dotfiles/local.zsh`, not in the repo

## Claude Code Config (`misc/dot-claude/`)

Stowed to `~/.claude`. What is tracked and what deliberately is not:

| Path                                             | Tracked | Notes                                                                                                                                                                                                                  |
| ------------------------------------------------ | ------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `CLAUDE.md`, `keybindings.json`, `statusline.sh` | yes     |                                                                                                                                                                                                                        |
| `hooks/block-bash.sh`                            | yes     | Global PreToolUse hook that blocks bare `pip`/`pipx`. `~/.claude/hooks` is folded into the repo                                                                                                                        |
| `mods/<name>/`                                   | yes     | Local hook plugins, loaded by `CLAUDE_CODE_PLUGIN_DIRS` in `settings.json` `env` (one path per mod, `:`-separated). `~/.claude/mods` is folded into the repo; the engine-written `.claude-plugin/types/` is gitignored |
| `memory/*.md`                                    | yes     | Working preferences; `CLAUDE.md` `@`-includes all but `MEMORY.md`. `~/.claude/memory` is folded into the repo, so a new file written there is already tracked; add its `@`-include and `MEMORY.md` line                |
| `settings.json`                                  | yes     | Portable settings only — permissions, plugins, status line, tui, notifications, and the `block-bash.sh` hook                                                                                                           |
| `~/.claude/settings.local.json`                  | **no**  | Machine-local permissions and model settings                                                                                                                                                                           |
| `plugins/installed_plugins.json`                 | **no**  | Runtime state: commit SHAs, absolute paths, timestamps                                                                                                                                                                 |

### Project Automations (`.claude/`)

These apply only to sessions opened in this repo.

| Path                                       | Purpose                                                                                 |
| ------------------------------------------ | --------------------------------------------------------------------------------------- |
| `.claude/settings.json`                    | Runs the lint hook after every Edit/Write. Allows `make lint`, `shellcheck`, `shfmt -d` |
| `.claude/hooks/lint-edited.sh`             | Runs the `make lint` check for the edited file. Exit 2 returns errors to Claude         |
| `.claude/hookify.block-no-verify.local.md` | Blocks git commands that skip `githooks/pre-commit`                                     |
| `.claude/skills/brew-sync/`                | `/brew-sync`: add installed but untracked packages to the Brewfile                      |
| `.claude/skills/adopt-dotfile/`            | `/adopt-dotfile <path>`: move a `$HOME` file into a stow package                        |

- The zsh and bash file lists in `lint-edited.sh` mirror `ZSH_FILES` and
  `BASH_SCRIPTS` in the Makefile. Update both together.
- Hookify requires the `.local.md` suffix. The rule is tracked all the same;
  only `.claude/*.local.json` is ignored.
- The hookify rule matches the whole command string. A command that only
  mentions `--no-verify`, such as a grep or a test, is blocked too. Put such
  strings in a script file and run the file.

## Linting and Commit Hooks

`githooks/pre-commit` (wired by `make githooks`) runs two things before every
commit, and `git commit --no-verify` bypasses both:

1. `gitleaks git --staged` — a secret scan. Reviewed, non-actionable findings
   go in `.gitleaksignore`.
2. `make lint` — each check skips cleanly if its tool is missing, so the target
   passes on a machine that lacks fish or markdownlint-cli2.
   `markdownlint-cli2` comes from mise. Non-interactive shells reach it through
   the shims dir that `zsh/dot-zshenv` puts on `PATH`; without that, the check
   skips silently instead of failing.
   Claude-facing files are excluded via `ignores` in `.markdownlint-cli2.jsonc`.
   markdownlint-cli2 reads config only from cwd (no parent search), so
   `~/.markdownlint-cli2.jsonc` applies only to runs from `~`.

No credentials live in this working tree, so `git clean -fdx` is safe here. It
deletes `.claude/settings.local.json` and `zsh/dot-zsh/completions/`; both are
reconstructible.
