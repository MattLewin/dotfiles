#!/usr/bin/env zsh -f
# Tests that `make lint` covers every tracked shell script, that
# .claude/hooks/lint-edited.sh agrees with the Makefile's file lists, and how
# the hook handles the files it's given. Run with `make test`.

setopt extendedglob

for tool in jq make git; do
    (( $+commands[$tool] )) || { print "(skipped: $tool not installed)"; exit 0; }
done

root="${0:A:h}/.."
lint_hook="$root/.claude/hooks/lint-edited.sh"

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

# Makefile variables, expanded by make itself
print -r -- $'print-%:\n\t@echo $($*)' >"$tmp/print.mk"
make_var() { make -s --no-print-directory -C "$root" -f Makefile -f "$tmp/print.mk" "print-$1"; }
sh_scripts=(${=$(make_var SH_SCRIPTS)})
bash_scripts=(${=$(make_var BASH_SCRIPTS)})
zsh_files=(${=$(make_var ZSH_FILES)})
check "Makefile lists are readable" test ${#sh_scripts} -gt 0 -a ${#bash_scripts} -gt 0 -a ${#zsh_files} -gt 0

# --- make lint covers every tracked shell script ---

tracked=(${(f)"$(git -C "$root" ls-files)"})
for f in $tracked; do
    [[ -f $root/$f ]] || continue
    [[ $f == *.zsh || $f == *.sh || "$(head -n 1 "$root/$f")" == '#!'*(sh|bash|zsh)* ]] || continue
    # *.zsh files are found by make lint's own `find`
    [[ $f == *.zsh ]] && continue
    check "make lint covers $f" eval '(( ${sh_scripts[(Ie)$f]} || ${bash_scripts[(Ie)$f]} || ${zsh_files[(Ie)$f]} ))'
done

# --- lint-edited.sh agrees with the Makefile ---

# Patterns of the hook's case arm whose command contains $1
hook_src=$(<"$lint_hook")
arm_patterns() {
    local before=${hook_src%%"$1"*}
    before=${before%')'*}
    before=${before##*';;'}
    before=${before##*'"$rel" in'}
    before=${before//\\$'\n'/ }
    local -a pats=(${(s:|:)before})
    print -rl -- ${(@)${(@)pats##[[:space:]]#}%%[[:space:]]#}
}
zsh_pats=(${(f)"$(arm_patterns 'zsh -n')"})
bash_pats=(${(f)"$(arm_patterns 'shellcheck -e SC1091 -s bash')"})
sh_pats=(${(f)"$(arm_patterns 'shellcheck -e SC1091 "$rel"')"})

matches_any() {
    local f=$1 p; shift
    for p in "$@"; do [[ $f == ${~p} ]] && return 0; done
    return 1
}
for f in $zsh_files; do check "lint-edited checks $f with zsh -n" matches_any "$f" $zsh_pats; done
for f in $bash_scripts; do check "lint-edited checks $f as bash" matches_any "$f" $bash_pats; done
for f in $sh_scripts; do check "lint-edited checks $f with shellcheck" matches_any "$f" $sh_pats; done

# Every file the hook names outright is one the Makefile lints the same way
for p in ${zsh_pats:#*\**}; do check "ZSH_FILES has $p" eval '(( ${zsh_files[(Ie)$p]} ))'; done
for p in ${bash_pats:#*\**}; do check "BASH_SCRIPTS has $p" eval '(( ${bash_scripts[(Ie)$p]} ))'; done
for p in ${sh_pats:#*\**}; do check "SH_SCRIPTS has $p" eval '(( ${sh_scripts[(Ie)$p]} ))'; done

# --- lint-edited.sh behavior ---

proj="$tmp/proj"
mkdir -p "$proj"
print -r -- 'print ok' >"$proj/good.zsh"
print -r -- 'if then fi (' >"$proj/broken.zsh"
print -r -- 'if then fi (' >"$tmp/outside.zsh"
ln -s "$proj/broken.zsh" "$tmp/link.zsh"

run_lint() {
    jq -n --arg f "$1" '{tool_input: {file_path: $f}}' |
        CLAUDE_PROJECT_DIR="$proj" sh "$lint_hook" 2>/dev/null
}
exits() { local want=$1; shift; run_lint "$@"; (( $? == want )); }

check "passes a clean file" exits 0 "$proj/good.zsh"
check "returns 2 for a file that fails its check" exits 2 "$proj/broken.zsh"
check "ignores files outside the project" exits 0 "$tmp/outside.zsh"
check "follows a symlink into the project" exits 2 "$tmp/link.zsh"
check "ignores a missing file" exits 0 "$proj/missing.zsh"
check "ignores input with no file path" eval '[[ $(print "{}" | CLAUDE_PROJECT_DIR="$proj" sh "$lint_hook"; print $?) == 0 ]]'

(( failures == 0 )) || { print "$failures test(s) failed"; exit 1; }
