#!/usr/bin/env zsh -f
# Tests for zsh/dot-zsh/plugins_builder.zsh, which writes ~/.zsh_plugins.txt
# for Antidote. HOME is a throwaway dir; aws and terminal-notifier are fake
# executables, and a fake `date` moves on a minute per call so runs look like
# separate shell starts. Run with `make test`.

builder="${0:A:h}/../zsh/dot-zsh/plugins_builder.zsh"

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
export HOME="$tmp/home"
mkdir -p "$HOME" "$tmp/bin" "$tmp/extra"
dest="$HOME/.zsh_plugins.txt"

print -r -- "#!/bin/sh
n=\$(cat \"$tmp/minute\" 2>/dev/null || echo 0)
echo \$((n + 1)) >\"$tmp/minute\"
echo \"Sat Dec  5 10:\$n:00 PST 2026\"" >"$tmp/bin/date"
for tool in aws terminal-notifier; do print -r -- '#!/bin/sh' >"$tmp/extra/$tool"; done
chmod +x "$tmp"/bin/* "$tmp"/extra/*

build() { path=("$@" /usr/bin /bin); rehash; source "$builder"; }
plugins() { grep -v '^#' "$dest"; }

# --- without the optional tools ---

build "$tmp/bin"
check "writes the plugin list" test -s "$dest"
check "lists the always-on plugins" eval 'plugins | grep -qx ajeetdsouza/zoxide && plugins | grep -qx zsh-users/zsh-autosuggestions'
check "loads syntax highlighting last" test "$(plugins | tail -n 1)" = "zsh-users/zsh-syntax-highlighting"
check "leaves out aws without the aws command" eval '! grep -q plugins/aws "$dest"'
check "leaves out background-notify without terminal-notifier" eval '! grep -q zsh-background-notify "$dest"'
check "leaves no temp file behind" test -z "$(print -l $dest.*(N))"

# --- unchanged list: no rewrite, so Antidote doesn't rebundle ---

touch -t 200001010000 "$dest"
touch -t 200001020000 "$tmp/ref"
build "$tmp/bin"
check "doesn't rewrite an unchanged list at a later time" test ! "$dest" -nt "$tmp/ref"

# --- with the optional tools ---

build "$tmp/bin" "$tmp/extra"
check "adds aws when the command exists" grep -qx 'ohmyzsh/ohmyzsh path:plugins/aws' "$dest"
check "adds background-notify with terminal-notifier" grep -qx 't413/zsh-background-notify' "$dest"
check "still loads syntax highlighting last" test "$(plugins | tail -n 1)" = "zsh-users/zsh-syntax-highlighting"
check "rewrites the list when it changes" test "$dest" -nt "$tmp/ref"
check "still leaves no temp file behind" test -z "$(print -l $dest.*(N))"

(( failures == 0 )) || { print "$failures test(s) failed"; exit 1; }
