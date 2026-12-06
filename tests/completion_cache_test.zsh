#!/usr/bin/env zsh -f
# Tests for the cached completions in completions.plugin.zsh, op.plugin.zsh
# and mise.plugin.zsh: each is generated once and regenerated only when its
# tool changes. The tools are fake executables that log their arguments.
# (uv's cache is covered in uv_plugin_test.zsh.) Run with `make test`.

plugins="${0:A:h}/../zsh/dot-zsh/plugins"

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
export HOME="$tmp/home" XDG_CACHE_HOME="$tmp/cache"
mkdir -p "$HOME" "$tmp/bin"
cache="$XDG_CACHE_HOME/zsh/completions"

# fake <name> [extra sh]: logs its args, prints a completion when asked for one
fake() {
    print -r -- "#!/bin/sh
echo \"$1 \$*\" >>\"$log\"
$2
echo '#compdef $1'" >"$tmp/bin/$1"
    chmod +x "$tmp/bin/$1"
}
fake ruff
fake ttl
fake op
fake mise 'case "$1" in
  activate) echo "MISE_ACTIVATED=1"; exit ;;
  --version) cat "'"$tmp"'/mise-version"; exit ;;
esac'
print -r -- "2026.12.3" >"$tmp/mise-version"
path=("$tmp/bin" /usr/bin /bin); rehash

typeset -a registered
compdef() { registered+=("$*"); }
compinit() { print -r -- "compinit $*" >>"$log"; }

generated() { grep -c "^$1 .*completion" "$log" 2>/dev/null; }

# --- completions.plugin.zsh ---

source "$plugins/completions.plugin.zsh"
check "writes a completion for each installed tool" eval '[[ -s $cache/_ruff && -s $cache/_ttl ]]'
check "uses each tool's own completion command" grep -qx 'ruff generate-shell-completion zsh' "$log"
check "skips tools that aren't installed" eval '[[ ! -e $cache/_ngrok && ! -e $cache/_mole ]]'
check "registers the installed tools" test "${(j:,:)registered}" = "_ruff ruff,_ttl ttl"
check "puts the cache dir on fpath" test "${fpath[1]}" = "$cache"

touch -t 203001010000 "$cache/_ruff" "$cache/_ttl"
source "$plugins/completions.plugin.zsh"
check "reuses caches newer than their tools" test "$(generated ruff)$(generated ttl)" = 11

touch -t 200001010000 "$cache/_ruff"
source "$plugins/completions.plugin.zsh"
check "regenerates when a tool is newer" test "$(generated ruff)" = 2
check "leaves other fresh caches alone" test "$(generated ttl)" = 1

: >"$cache/_ttl"
source "$plugins/completions.plugin.zsh"
check "regenerates an empty cache file" test "$(generated ttl)" = 2

# --- op.plugin.zsh ---

registered=()
source "$plugins/op.plugin.zsh"
check "op: writes its completion" grep -q '#compdef op' "$cache/_op"
check "op: registers it" test "${(j:,:)registered}" = "_op op"
touch -t 203001010000 "$cache/_op"
source "$plugins/op.plugin.zsh"
check "op: runs op only when its cache is stale" test "$(grep -c '^op ' "$log")" = 1

# --- mise.plugin.zsh ---

zfunc="$HOME/.zfunc"
zfunc_once() { local -a hits=(${(M)fpath:#$zfunc}); (( ${#hits} == 1 )); }
source "$plugins/mise.plugin.zsh"
check "mise: activates" test "${MISE_ACTIVATED:-}" = 1
check "mise: writes its completion" grep -q '#compdef mise' "$zfunc/_mise"
check "mise: records the version it was made with" test "$(<"$zfunc/_mise.version")" = "2026.12.3"
check "mise: adds ~/.zfunc to fpath once" zfunc_once

source "$plugins/mise.plugin.zsh"
check "mise: reuses the completion for the same version" test "$(grep -c '^mise completion' "$log")" = 1
check "mise: still adds ~/.zfunc only once" zfunc_once

print -r -- "2027.1.0" >"$tmp/mise-version"
source "$plugins/mise.plugin.zsh"
check "mise: regenerates after an upgrade" test "$(grep -c '^mise completion' "$log")" = 2
check "mise: records the new version" test "$(<"$zfunc/_mise.version")" = "2027.1.0"

(( failures == 0 )) || { print "$failures test(s) failed"; exit 1; }
