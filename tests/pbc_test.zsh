#!/usr/bin/env zsh -f
# Tests for pbc in zsh/dot-zsh/aliases.zsh. pbcopy and tmux are stubbed, so
# the real clipboard is never touched. Run with `make test`.

export TERM=${TERM:-xterm-256color}
source "${0:A:h}/../zsh/dot-zsh/aliases.zsh"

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

pbcopy() { cat >"$tmp/pbcopy"; }
tmux() { print -r -- "$*" >"$tmp/tmux-args"; cat >"$tmp/tmux"; }
reset() { rm -f "$tmp"/pbcopy "$tmp"/tmux "$tmp"/tmux-args "$tmp"/tty; }

print -r -- "from file" >"$tmp/a.txt"
print -r -- "second" >"$tmp/b.txt"

# --- local (no SSH, no tmux) ---

unset TMUX SSH_TTY
reset
print -r -- "from stdin" | pbc
check "copies stdin" test "$(<"$tmp/pbcopy")" = "from stdin"
check "strips the trailing newline" test "$(wc -c <"$tmp/pbcopy" | tr -d ' ')" = 10
check "no tmux call outside tmux" test ! -e "$tmp/tmux"

reset
pbc "$tmp/a.txt"
check "copies a file argument" test "$(<"$tmp/pbcopy")" = "from file"

reset
pbc "$tmp/a.txt" "$tmp/b.txt"
check "concatenates several files" test "$(<"$tmp/pbcopy")" = $'from file\nsecond'

reset
pbc "$tmp/missing.txt" 2>/dev/null; rc=$?
check "fails on a missing file" test $rc -ne 0
check "copies nothing on a missing file" test ! -e "$tmp/pbcopy"

# --- over SSH, outside tmux: OSC 52 to the tty ---

reset
SSH_TTY="$tmp/tty"
print -rn -- "hi" | pbc
check "SSH still copies locally" test "$(<"$tmp/pbcopy")" = "hi"
check "SSH writes OSC 52 to the tty" test "$(<"$tmp/tty")" = $'\e]52;c;aGk=\a'

# --- inside tmux: tmux load-buffer -w ---

reset
TMUX=/tmp/tmux-501/default,1,0
print -rn -- "hi" | pbc
check "tmux gets the text" test "$(<"$tmp/tmux")" = "hi"
check "tmux is asked to forward to the client" test "$(<"$tmp/tmux-args")" = "load-buffer -w -"
check "no raw OSC 52 inside tmux" test ! -e "$tmp/tty"

(( failures == 0 )) || { print "$failures test(s) failed"; exit 1; }
