---
name: adopt-dotfile
description: Move an existing file or directory from $HOME into the right stow package and link it back.
disable-model-invocation: true
argument-hint: <path under $HOME>
---

# Adopt $HOME file into dotfiles

Target: `$ARGUMENTS`. Stop + report at first failed check. Don't commit.

## 1. Check

- Must exist under `$HOME` and not already resolve into repo (`realpath`).
- `gitleaks dir --no-banner <path>`; any finding → stop. Credentials go in `~/.config/dotfiles/api_tokens.zsh` or a local override file, never repo (CLAUDE.md "Local overrides").
- Directory: list contents, flag caches/logs/history/machine-specific state, ask user which parts to adopt.

## 2. Package + path

- Package: `zsh`/`bash`/`git`/`tmux` for those tools, `macOS` for macOS-only files, else `misc`. Check where similar files live; ask if unclear.
- Repo path: path relative to `$HOME`, every component's leading `.` → `dot-` (`~/.config/foo/.bar` → `misc/dot-config/foo/dot-bar`).
- Stow ignores `scripts`, `.DS_Store`, `*.example`, `README.*`, `LICENSE.*` (Makefile `STOW_IGNORE` + stow defaults); warn on match.

## 3. Move, keep dirs unfolded

1. Record every dir in target: `find <path> -type d`.
2. `mkdir -p` destination's parent in repo; `mv` target there.
3. `mkdir -p` each recorded dir back under `$HOME`. Missing target dir → stow folds it → tools write into working tree (CLAUDE.md "Folding").

## 4. Dry run, then stow

```sh
stow -n --verbose=1 --restow --dotfiles --target "$HOME/" \
  --ignore='^scripts$' --ignore='\.DS_Store$' --ignore='\.example$' <package>
```

Need: `LINK` per adopted file, no conflicts, no `LINK` for a dir. Failure → `mv` files back, stop. Else `make dotfiles`; `ls -l` confirms each target is a symlink into repo.

## 5. Lint coverage

- New sh/bash/zsh script without `.zsh` extension → add to Makefile `SH_SCRIPTS`/`BASH_SCRIPTS`/`ZSH_FILES`, and matching case in `.claude/hooks/lint-edited.sh` unless hook already matches by extension (`*.sh`).
- Dir will receive runtime files → add them to `.gitignore`.
- `make lint`, then show `git status --short`.
