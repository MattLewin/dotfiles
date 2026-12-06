#!/usr/bin/env zsh -f
# Tests for path and piplist in zsh/dot-zsh/fzf.zsh. fzf, rg and uv are stubbed
# by fake executables on PATH, so nothing real is run. Run with `make test`.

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
for a in "\$@"; do echo "fzf: \$a" >>"$calls"; done
head -n 1
EOF
cat >"$stub_dir/uv" <<EOF
#!/bin/sh
echo "uv: \$*" >>"$calls"
echo "Using Python 3.15 environment at: .venv" >&2
printf 'requests v2.32.0\nidna v3.10\n'
EOF
chmod +x "$stub_dir"/{rg,fzf,uv}
path=("$stub_dir" /usr/bin /bin); rehash

# fzf.zsh returns early without a tty; load it with that guard removed
src=$(<"${0:A:h}/../zsh/dot-zsh/fzf.zsh")
eval "${src/'[[ -t 0 ]] || return 0'/}"

# --- path ---

out=$(path 2>&1); rc=$?
check "path returns 0 on a selection" test $rc -eq 0
check "path prints the selected dir instead of running it" test "$out" = "$stub_dir"

# --- piplist ---

rm -f "$calls"
out=$(piplist 2>&1); rc=$?
check "piplist returns 0 on a selection" test $rc -eq 0
check "piplist prints the package name only" test "$out" = requests
check "piplist lists top-level packages via uv" grep -qx 'uv: pip tree --depth 0' "$calls"
check "piplist previews with uv pip show" grep -qx 'fzf: --preview=uv pip show {1}' "$calls"
check "pip3list is gone" test $+functions[pip3list] -eq 0

(( failures == 0 )) || { print "$failures test(s) failed"; exit 1; }
