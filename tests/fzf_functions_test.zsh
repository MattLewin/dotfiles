#!/usr/bin/env zsh -f
# Tests for path in zsh/dot-zsh/fzf.zsh. fzf and rg are stubbed by
# fake executables on PATH, so nothing real is run. Run with `make test`.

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

# Fake rg passes input through; fake fzf logs its args and picks the first line
print -r -- '#!/bin/sh
cat' >"$stub_dir/rg"
cat >"$stub_dir/fzf" <<EOF
#!/bin/sh
for a in "\$@"; do echo "fzf: \$a" >>"$calls"; done
head -n 1
EOF
chmod +x "$stub_dir"/{rg,fzf}
path=("$stub_dir" /usr/bin /bin); rehash

# fzf.zsh returns early without a tty; load it with that guard removed
src=$(<"${0:A:h}/../zsh/dot-zsh/fzf.zsh")
eval "${src/'[[ -t 0 ]] || return 0'/}"

# --- path ---

out=$(path 2>&1); rc=$?
check "path returns 0 on a selection" test $rc -eq 0
check "path prints the selected dir instead of running it" test "$out" = "$stub_dir"

(( failures == 0 )) || { print "$failures test(s) failed"; exit 1; }
