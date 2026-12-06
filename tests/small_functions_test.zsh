#!/usr/bin/env zsh -f
# Tests for small helpers: complement_color, random and lofi (aliases.zsh),
# the brew wrapper (brew.plugin.zsh) and copypath (copypath.plugin.zsh).
# brew, pbcopy and ffmpeg are fakes that log their arguments; nothing is
# installed, copied or encoded. Run with `make test`.

dot_zsh="${0:A:h}/../zsh/dot-zsh"
export TERM=${TERM:-xterm-256color}
source "$dot_zsh/aliases.zsh"
source "$dot_zsh/plugins/brew.plugin.zsh"
source "$dot_zsh/plugins/copypath.plugin.zsh"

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
mkdir "$tmp/bin" "$tmp/empty"

# --- complement_color ---

check "complements a hex color" test "$(complement_color 33A1C9)" = "#CC5E36"
check "accepts a leading #" test "$(complement_color '#000000')" = "#FFFFFF"
check "accepts lowercase" test "$(complement_color ffffff)" = "#000000"
complement_color 12345 >/dev/null; rc=$?
check "rejects a short code" test $rc -eq 1
complement_color GGGGGG >/dev/null; rc=$?
check "rejects non-hex digits" test $rc -eq 1
complement_color >/dev/null; rc=$?
check "prints usage with no argument" test $rc -eq 1

# --- random ---

check "random 1 is always 1" test "$(random 1)" = 1
in_range=1
repeat 50; do n=$(random 6); (( n >= 1 && n <= 6 )) || in_range=0; done
check "random 6 stays within 1..6" test $in_range -eq 1
random >/dev/null; rc=$?
check "random needs exactly one argument" test $rc -eq 1

# --- lofi (ffmpeg stubbed) ---

ffmpeg() { print -r -- "${(j:|:)@}" >>"$log"; }
lofi_calls() { rm -f "$log"; lofi "$@" >/dev/null; }

lofi_calls take.wav; rc=$?
check "lofi needs an effect flag" test $rc -eq 1 -a ! -e "$log"
lofi_calls -radio; rc=$?
check "lofi needs a file" test $rc -eq 1 -a ! -e "$log"

lofi_calls -radio my.take.wav
check "lofi -radio encodes once" test "$(wc -l <"$log" | tr -d ' ')" = 1
check "lofi -radio names the output <base>-radio.<ext>" eval '[[ $(<$log) == "-i|my.take.wav|-af|"*"|-c:a|pcm_s24le|my.take-radio.wav" ]]'
check "lofi -radio band-limits to 400-3500 Hz" grep -q 'between(f,400,3500)' "$log"

lofi_calls -wt take.wav
check "lofi -wt names the output <base>-wt.<ext>" eval '[[ $(<$log) == *"|take-wt.wav" ]]'
check "lofi -wt band-limits to 600-2500 Hz" grep -q 'between(f,600,2500)' "$log"

lofi_calls -wt -radio take.wav
outputs=(${(f)"$(<$log)"}); outputs=(${outputs##*|})
check "lofi with both flags makes both files" test "${(j: :)outputs}" = "take-radio.wav take-wt.wav"
unfunction ffmpeg

# --- brew wrapper ---

print -r -- "#!/bin/sh
echo \"brew \$*\" >>\"$log\"
case \"\$*\" in
  outdated) printf 'git (2.1) < 2.2\nfd (9.0) < 10.0\n' ;;
  'list --installed-on-request') echo git ;;
  'list --cask') echo ghostty ;;
esac" >"$tmp/bin/brew"
chmod +x "$tmp/bin/brew"
path=("$tmp/bin" /usr/bin /bin); rehash
brew_calls() { rm -f "$log"; brew "$@" >"$tmp/out"; cat "$log"; }

check "brew outdated asks brew" test "$(brew_calls outdated)" = "brew outdated"
check "brew outdated prints just the names" eval '[[ $(<$tmp/out) == *git* && $(<$tmp/out) == *fd* && $(<$tmp/out) != *"<"* ]]'
check "brew outdated with options passes through" test "$(brew_calls outdated --json)" = "brew outdated --json"
check "brew uses limits to installed, recursively" test "$(brew_calls uses openssl@3)" = "brew uses --installed --recursive openssl@3"
check "brew requested lists formulae and casks" test "$(brew_calls requested)" = $'brew list --installed-on-request\nbrew list --cask'
check "brew requested labels both" eval '[[ $(<$tmp/out) == *Formulae*git*Casks*ghostty* ]]'
check "other brew commands pass through" test "$(brew_calls install --cask foo)" = "brew install --cask foo"

# --- copypath (pbcopy stubbed) ---

print -r -- "#!/bin/sh
cat >\"$tmp/clip\"" >"$tmp/bin/pbcopy"
chmod +x "$tmp/bin/pbcopy"
rehash
mkdir -p "$tmp/work/sub"
cd "$tmp/work"

out=$(copypath)
check "copies \$PWD by default" test "$(<"$tmp/clip")" = "$PWD"
check "says what it copied" test "$out" = "$PWD copied to clipboard"
copypath sub/../notes.txt >/dev/null
check "makes a relative path absolute" test "$(<"$tmp/clip")" = "$PWD/notes.txt"
copypath /etc/hosts >/dev/null
check "keeps an absolute path" test "$(<"$tmp/clip")" = "/etc/hosts"

out=$(path=("$tmp/empty"); copypath 2>&1); rc=$?
check "fails without a clipboard command" test $rc -eq 1
check "says no clipboard command was found" eval '[[ $out == *"no clipboard command found"* ]]'

(( failures == 0 )) || { print "$failures test(s) failed"; exit 1; }
