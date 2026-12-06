#!/usr/bin/env zsh -f
# Tests for sortmarks in zsh/dot-zsh/aliases.zsh, on throwaway CSV files.
# Run with `make test`.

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
cd "$tmp"

print -rl -- 'Timecode,Note' '00:02:10,b' '00:00:05,a' '00:10:00,c' >unsorted.csv
print -rl -- 'Timecode,Note' '00:00:05,a' '00:02:10,b' >sorted.csv
print -rl -- 'Timecode,Note' '00:00:09,z' '00:00:01,y' >second.csv
print -r -- 'Timecode,Note' >header-only.csv
touch -t 200001010000 sorted.csv

sortmarks unsorted.csv sorted.csv second.csv header-only.csv

check "sorts rows by timestamp" test "$(<unsorted.csv)" = $'Timecode,Note\n00:00:05,a\n00:02:10,b\n00:10:00,c'
check "keeps the header first" test "$(head -n 1 second.csv)" = "Timecode,Note"
check "sorts every file given" test "$(<second.csv)" = $'Timecode,Note\n00:00:01,y\n00:00:09,z'
check "leaves a header-only file as is" test "$(<header-only.csv)" = "Timecode,Note"
touch -t 200001020000 ref
check "leaves an already-sorted file's mtime alone" test ! sorted.csv -nt ref
check "leaves no .tmp files" test -z "$(print -l *.tmp(N))"

err=$(sortmarks missing.csv 2>&1)
check "reports a missing file" test "$err" = "sortmarks: missing.csv: no such file"
check "doesn't create a missing file" test ! -e missing.csv
check "leaves no .tmp for a missing file" test ! -e missing.csv.tmp

(( failures == 0 )) || { print "$failures test(s) failed"; exit 1; }
