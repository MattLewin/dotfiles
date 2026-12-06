#!/usr/bin/env zsh -f
# Tests for zsh/dot-zsh/plugins/uv.plugin.zsh: the pip/pipx wrappers and the
# cached uv/uvx completions. uv and uvx are fake executables that log their
# arguments; nothing is installed. Run with `make test`.

plugin="${0:A:h}/../zsh/dot-zsh/plugins/uv.plugin.zsh"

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

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
log="$tmp/log"
export XDG_CACHE_HOME="$tmp/cache"
cache="$XDG_CACHE_HOME/zsh/completions"

mkdir "$tmp/bin"
for tool in uv uvx; do
    print -r -- "#!/bin/sh
echo \"$tool \$*\" >>\"$log\"
case \"\$*\" in
  --version) echo '$tool 0.9.0' ;;
  *completion*) echo '#compdef $tool' ;;
esac" >"$tmp/bin/$tool"
done
chmod +x "$tmp"/bin/*
path=("$tmp/bin" /usr/bin /bin); rehash

typeset -a registered
compdef() { registered+=("$*"); }

source "$plugin"

called() { rm -f "$log"; "$@" >"$tmp/out" 2>&1; grep -v -e '--version' "$log" 2>/dev/null; }

# --- pip/pip3 -> uv pip ---

check "pip runs uv pip" test "$(called pip install requests)" = "uv pip install requests"
check "pip3 runs uv pip" test "$(called pip3 list)" = "uv pip list"

called pip --version >/dev/null
check "pip --version names the wrapper" grep -q '^pip (shim) -> uv pip | uv 0.9.0$' "$tmp/out"
check "pip --version doesn't run uv pip" eval '! grep -q "uv pip" "$log"'
called pip -V >/dev/null
check "pip -V names the wrapper too" grep -q '^pip (shim)' "$tmp/out"

# --- pipx -> uv tool / uvx ---

check "pipx install runs uv tool install" test "$(called pipx install ruff)" = "uv tool install ruff"
check "pipx list runs uv tool list" test "$(called pipx list)" = "uv tool list"
check "pipx run runs uvx" test "$(called pipx run ruff check .)" = "uvx ruff check ."

called pipx --version >/dev/null
check "pipx --version names both uv and uvx" grep -q '^pipx (shim) -> uv tool / uvx | uv 0.9.0 | uvx 0.9.0$' "$tmp/out"

# --- cached completions ---

check "writes the uv completion" grep -q '#compdef uv' "$cache/_uv"
check "writes the uvx completion" grep -q '#compdef uvx' "$cache/_uvx"
check "registers both completions" test "${(j:,:)registered}" = "_uv uv,_uvx uvx"
check "adds the cache dir to fpath" test "${fpath[1]}" = "$cache"

rm -f "$log"
touch -t 203001010000 "$cache/_uv" "$cache/_uvx"
source "$plugin"
check "reuses a cache newer than the binary" eval '! grep -q completion "$log" 2>/dev/null'

touch -t 200001010000 "$cache/_uv"
source "$plugin"
check "regenerates when the binary is newer" grep -qx 'uv generate-shell-completion zsh' "$log"
check "leaves the fresh uvx cache alone" eval '! grep -q "uvx --generate" "$log"'

# --- uv missing ---

(
    unfunction pip pip3 pipx
    path=(/usr/bin /bin); rehash
    source "$plugin"
    (( ! $+functions[pip] && ! $+functions[pipx] ))
); check "defines nothing without uv" test $? -eq 0

(( failures == 0 )) || { print "$failures test(s) failed"; exit 1; }
