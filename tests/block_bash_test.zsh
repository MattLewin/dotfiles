#!/usr/bin/env zsh -f
# Tests for misc/dot-claude/hooks/block-bash.sh, the PreToolUse hook that
# blocks bare pip/pipx. Feeds it hook JSON; nothing is installed or run.
# Run with `make test`.

for tool in jq bash; do
    (( $+commands[$tool] )) || { print "(skipped: $tool not installed)"; exit 0; }
done

hook="${0:A:h}/../misc/dot-claude/hooks/block-bash.sh"

failures=0
check() {
    local name=$1; shift
    if "$@"; then
        print "ok   - $name"
    else
        print "FAIL - $name"
        (( failures++ ))
    fi
}

run_hook() { jq -n --arg c "$1" '{tool_input: {command: $c}}' | bash "$hook" 2>/dev/null; }
blocks() { run_hook "$1"; (( $? == 2 )); }
allows() { run_hook "$1"; (( $? == 0 )); }

# Run by pip, pipx or python -m pip, however it's wrapped
block_cases=(
    'pip install requests'
    'pip'
    'pip3 install x'
    'pip3.12 install x'
    'pipx install ruff'
    '/usr/bin/pip install x'
    "'pip' install x"
    'python -m pip install x'
    'python3 -m pip install x'
    'python3.12 -I -m pip install x'
    '/opt/homebrew/bin/python3 -m pip list'
    'python -mpip install x'
    'sudo pip install x'
    'sudo -u root pip install x'
    'FOO=1 pip install x'
    'env pip install x'
    'env FOO=1 pip install x'
    'env -u HOME pip install x'
    'command pip install x'
    'exec pip install x'
    'nohup pip install x &'
    'time pip install x'
    'nice -n 10 pip install x'
    'timeout 60 pip install x'
    'xargs pip install'
    'xargs -n 1 pip install'
    'cat reqs | pip install -r /dev/stdin'
    'cd proj && pip install .'
    'true; pip install x'
    'false || pip install x'
    '(cd proj; pip install .)'
    'echo $(pip --version)'
    'echo `pip --version`'
    $'if true; then\n  pip install x\nfi'
    'for p in a b; do pip install $p; done'
    'bash -c "pip install x"'
    "sh -c 'cd /tmp && pip install x'"
    'bash -lc "pip install x"'
)

# Mention pip without running it
allow_cases=(
    'uv pip install x'
    'uv tool install ruff'
    'uvx ruff check .'
    'echo pip install x'
    'git commit -m "drop pip; use uv"'
    "git commit -m 'switch (pip install) to uv'"
    "rg 'foo|pip install' file"
    'grep -n pip requirements.txt'
    $'cat <<EOF\npip install y\nEOF'
    $'cat >notes.md <<\'EOF\'\nsteps:\npip install y; pipx run z\nEOF'
    'xargs grep pip'
    'command -v pip'
    'sudo apt install python3-pip'
    'brew info pipx'
    'pipenv install'
    'pip-compile requirements.in'
    'python -m venv .venv'
    "python -c 'import pip'"
    'ls ~/.local/bin'
)

# These need shfmt's parser; without it the hook only has the text fallback
if (( $+commands[shfmt] )); then
    for c in $block_cases; do check "blocks: ${c//$'\n'/⏎}" blocks "$c"; done
    for c in $allow_cases; do check "allows: ${c//$'\n'/⏎}" allows "$c"; done
else
    print "(skipped: shfmt not installed; parser cases)"
fi

err=$(jq -n '{tool_input: {command: "pip install x"}}' | bash "$hook" 2>&1 >/dev/null)
check "says to use uv" test "${err#*use uv instead}" != "$err"
check "allows input with no command" eval '[[ $(print "{}" | bash "$hook"; print $?) == 0 ]]'

# --- fallback: commands shfmt can't parse, or no shfmt at all ---

# zsh-only syntax fails shfmt's parse; the text check still applies
check "fallback blocks: zsh syntax then pip" blocks 'print -l ${(k)commands}; pip install x'
check "fallback allows: zsh syntax alone" allows 'print -l ${(k)commands}'

stub_dir=$(mktemp -d)
trap 'rm -rf "$stub_dir"' EXIT
ln -s "${commands[jq]}" "$stub_dir/jq"

fallback_block=('pip install x' 'sudo pip install x' 'python3 -m pip install x' 'cd proj && pip install .')
fallback_allow=('uv pip install x' 'echo pip install x')

# Without shfmt on PATH
(
    failures=0
    path=("$stub_dir" /usr/bin /bin)
    for c in $fallback_block; do check "no shfmt blocks: $c" blocks "$c"; done
    for c in $fallback_allow; do check "no shfmt allows: $c" allows "$c"; done
    exit $failures
); (( failures += $? ))

# With a shfmt that fails to parse anything
print -r -- $'#!/bin/sh\nexit 1' >"$stub_dir/shfmt"
chmod +x "$stub_dir/shfmt"
(
    failures=0
    path=("$stub_dir" $path)
    for c in $fallback_block; do check "failing shfmt blocks: $c" blocks "$c"; done
    for c in $fallback_allow; do check "failing shfmt allows: $c" allows "$c"; done
    exit $failures
); (( failures += $? ))

(( failures == 0 )) || { print "$failures test(s) failed"; exit 1; }
