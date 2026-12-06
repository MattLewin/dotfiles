#!/usr/bin/env zsh -f
# Tests for zsh/dot-zsh/plugins/aliases.plugin.zsh. rg and fzf are stubbed by
# fake executables on PATH, so the real fzf is never run. Run with `make test`.

source "${0:A:h}/../zsh/dot-zsh/plugins/aliases.plugin.zsh"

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

stub_dir=$(mktemp -d)
trap 'rm -rf "$stub_dir"' EXIT
calls="$stub_dir/calls"

# Fake rg passes input through, but like ~/.ripgreprc's --line-number --column
# it prefixes "1:1:" unless called with --no-config. Fake fzf logs its args and
# picks the first line.
print -r -- '#!/bin/sh
case " $* " in *" --no-config "*) cat ;; *) sed "s/^/1:1:/" ;; esac' >"$stub_dir/rg"
cat >"$stub_dir/fzf" <<EOF
#!/bin/sh
echo "\$*" >>"$calls"
head -n 1
EOF
chmod +x "$stub_dir/rg" "$stub_dir/fzf"

unalias -m '*'
alias zzz='echo hi'

# --- fzf present ---

path=("$stub_dir" /usr/bin /bin); rehash
out=$(aliases foo); rc=$?
check "returns 0 on a selection" test $rc -eq 0
check "prints the whole alias line" test "$out" = "zzz='echo hi'"
check "uses fzf's built-in tmux mode" test "${$(<"$calls")#--tmux }" != "$(<"$calls")"
check "passes the query through" test "${$(<"$calls")#*--query=foo}" != "$(<"$calls")"

# --- fzf missing ---

rm -f "$stub_dir/fzf"; rehash
out=$(aliases 2>&1); rc=$?
check "returns 127 when fzf is missing" test $rc -eq 127
check "says fzf is missing" test "$out" = "aliases: fzf not found"

(( failures == 0 )) || { print "$failures test(s) failed"; exit 1; }
