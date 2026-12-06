#!/usr/bin/env zsh -f
# Tests that the test suite skips, rather than fails, on a machine missing
# the tools some tests need, and that the pre-commit hook runs it. Each case
# runs with a PATH holding only the tools it allows. Run with `make test`.

tests="${0:A:h}"
root="$tests/.."
zsh_bin=${commands[zsh]:-$ZSH_NAME}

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
mkdir "$tmp/none" "$tmp/jq-bash" "$tmp/make-only"
ln -s "${commands[jq]}" "$tmp/jq-bash/jq"
ln -s "${commands[bash]}" "$tmp/jq-bash/bash"
ln -s "${commands[make]}" "$tmp/make-only/make"

# skips <file> <PATH> <message>: exits 0 and prints the skip message
skips() {
    local out rc
    out=$(PATH=$2 "$zsh_bin" -f "$tests/$1" 2>&1); rc=$?
    (( rc == 0 )) && [[ $out == *"$3"* ]]
}

check "block_bash skips without jq" skips block_bash_test.zsh "$tmp/none" "(skipped: jq not installed)"
check "lint_lists skips without jq" skips lint_lists_test.zsh "$tmp/none" "(skipped: jq not installed)"
check "git_ignored skips without git" skips git_ignored_test.zsh "$tmp/none" "(skipped: git not installed)"

# No shfmt: the parser cases skip, the text-fallback cases still run and pass
check "block_bash runs its fallback cases without shfmt" \
    skips block_bash_test.zsh "$tmp/jq-bash:/usr/bin:/bin" "(skipped: shfmt not installed; parser cases)"

# stderr has the Makefile's own $(shell uname) etc. failing on this bare PATH
out=$(PATH="$tmp/make-only" make -s --no-print-directory -C "$root" test 2>/dev/null); rc=$?
check "make test skips without zsh" eval '(( rc == 0 )) && [[ $out == "(skipped: zsh not installed)" ]]'

check "pre-commit runs the tests after lint" grep -q 'make .* lint test$' "$root/githooks/pre-commit"

(( failures == 0 )) || { print "$failures test(s) failed"; exit 1; }
