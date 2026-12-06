Never bare `pip`, `pip3`, `python -m pip`, `pipx`. pip → `uv add`/`uv sync`/`uv pip`; pipx → `uv tool install`/`uvx`. uv-managed project (`uv.lock`) → `uv run <cmd>`. Project activates own virtualenv (e.g. direnv `layout python3`) → run tools as project documents, `uv pip` there.

**Why:** user replaced pip/pipx with uv throughout toolchain.

- Global PreToolUse hook `~/.claude/hooks/block-bash.sh` blocks bare commands; slip = failed call. Parses with `shfmt` (quotes/heredocs safe; sees through sudo/env/xargs, `sh -c`). zsh-only syntax or no shfmt → falls back to text split on `; & | ( ) { }` + newlines, where `pip` text after those trips it; then write such text with Write.
- macOS: Python CLI loading Homebrew dylibs via ctypes/cffi (e.g. `weasyprint`) fails on uv's Python with `cannot load library 'libgobject-2.0-0'` (doesn't search `/opt/homebrew/lib`). Install on Homebrew's Python: `uv tool install --force --python /opt/homebrew/opt/python@3.15/bin/python3.15 <tool>`.
- Homebrew removes a Python version once no formula depends on it → tools/venvs built on it break; reinstall against version Homebrew still has (`ls /opt/homebrew/opt | grep python@`).
- Never `uv tool upgrade --all --python X`: also moves Homebrew-Python tools onto uv's Python, breaking them. Name tools to move, or reinstall Homebrew-Python ones after.
