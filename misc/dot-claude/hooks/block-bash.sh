#!/usr/bin/env bash
# PreToolUse(Bash): block bare pip/pipx (use uv).
#
# Parses the command with shfmt and checks every simple command in it
# (pipelines, lists, subshells, $(...), loop and if bodies), looking through
# wrappers such as sudo, env and xargs, and into sh -c strings. Quoted text and
# heredoc bodies are never commands, so mentioning pip there is fine.
# Without shfmt, or for a command it can't parse (zsh-only syntax), falls back
# to splitting the text on ;&|(){} and checking each piece's first word.

msg="Blocked: use uv instead of pip/pipx (uv add, uv sync, uv pip, uv tool install, uvx)."

# jq over shfmt's syntax tree: emits "block" for a command that runs pip, pipx
# or python -m pip, and {"sub": text} for each sh -c string, checked in turn.
# A word that isn't plain text ($var, $(...)) is null and never matches.
# shellcheck disable=SC2016  # $w, $cmd etc. are jq variables, not shell ones
jq_walk='
def lit:
  if .Type == "Lit" or .Type == "SglQuoted" then .Value
  elif .Type == "DblQuoted" then
    [.Parts[]? | lit] | if any(. == null) then null else join("") end
  else null end;
def word: [.Parts[] | lit] | if any(. == null) then null else join("") end;
def base: split("/") | last;
def is_pip: test("^(pip[0-9.]*|pipx)$");
# Wrappers to look through, each with its options that take a separate value
def wrappers: {
  command: [],
  nohup: [],
  doas: ["-u", "-C"],
  env: ["-u", "-C", "-S"],
  exec: ["-a"],
  nice: ["-n"],
  sudo: ["-u", "-g", "-C", "-D", "-h", "-p", "-r", "-t", "-T", "-U"],
  time: ["-f", "-o"],
  timeout: ["-s", "-k"],
  xargs: ["-n", "-I", "-L", "-P", "-d", "-s", "-E", "-a", "-J", "-R", "-S"]
};
def skip_opts($w):
  if length == 0 or .[0] == null then .
  elif .[0] == "--" then .[1:]
  elif $w == "env" and (.[0] | test("^[A-Za-z_][A-Za-z0-9_]*=")) then .[1:] | skip_opts($w)
  elif .[0] | startswith("-") then
    .[0] as $o
    | (if wrappers[$w] | any(. == $o) then .[2:] else .[1:] end)
    | skip_opts($w)
  else . end;
def unwrap:
  if length == 0 or .[0] == null then .
  else (.[0] | base) as $w
    | if $w == "command" and (.[1:] | any(. == "-v" or . == "-V")) then []
      elif wrappers | has($w) then
        .[1:] | skip_opts($w) | (if $w == "timeout" then .[1:] else . end) | unwrap
      else . end
  end;
def runs_pip_module:
  if length == 0 or .[0] == null then false
  elif .[0] == "-m" then (.[1] // "") | is_pip
  elif .[0] | startswith("-m") then .[0][2:] | is_pip
  elif .[0] == "-X" or .[0] == "-W" then .[2:] | runs_pip_module
  elif .[0] | startswith("-") then .[1:] | runs_pip_module
  else false end;
def sh_c:
  if length == 0 or .[0] == null then empty
  elif .[0] | test("^-[A-Za-z]*c[A-Za-z]*$") then .[1] // empty
  elif .[0] | startswith("-") then .[1:] | sh_c
  else empty end;
.. | objects | select(.Type == "CallExpr" and (.Args | length) > 0)
| [.Args[] | word] | unwrap
| select(length > 0 and .[0] != null)
| (.[0] | base) as $cmd
| if $cmd | is_pip then "block"
  elif ($cmd | test("^python[0-9.]*$")) and (.[1:] | runs_pip_module) then "block"
  elif $cmd | test("^(ba|da|k|z)?sh$") then .[1:] | sh_c | {sub: .}
  else empty end
'

# Text-only check: one segment per line, leading whitespace and wrapper words stripped.
fallback() {
  printf '%s\n' "$1" | tr ';&|(){}' '\n' |
    sed -E 's/^[[:space:]!$]*//; s/^((sudo|time|exec|nohup|xargs)( +-[^ ]+)* +)+//' |
    grep -Eq '^([^ ]*/)?(pip[0-9.]*|pipx)( |$)|^([^ ]*/)?python[0-9.]*( +-[^ ]+)* +-m +pip( |$)'
}

# Succeeds when command text $1 runs pip; $2 is the sh -c nesting depth.
runs_pip() {
  local depth=${2:-0} tree line
  [ "$depth" -gt 5 ] && return 1
  if command -v shfmt >/dev/null 2>&1 && tree=$(printf '%s\n' "$1" | shfmt --to-json 2>/dev/null); then
    while IFS= read -r line; do
      [ "$line" = '"block"' ] && return 0
      runs_pip "$(printf '%s' "$line" | jq -r .sub)" $((depth + 1)) && return 0
    done < <(printf '%s' "$tree" | jq -c "$jq_walk")
    return 1
  fi
  fallback "$1"
}

cmd=$(jq -r '.tool_input.command // empty')
[ -z "$cmd" ] && exit 0

if runs_pip "$cmd"; then
  echo "$msg" >&2
  exit 2
fi
exit 0
