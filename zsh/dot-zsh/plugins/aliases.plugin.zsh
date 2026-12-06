# aliases.plugin.zsh

# Overwrite any existing aliases() definition deterministically
if (( $+functions[aliases] )); then
  unset -f aliases
fi

aliases() {
  # Hard requirement checks (no fallbacks)
  (( $+commands[rg] )) || { print -r -- "aliases: ripgrep (rg) not found" >&2; return 127; }
  (( $+commands[fzf] )) || { print -r -- "aliases: fzf not found" >&2; return 127; }

  # --tmux opens a popup inside tmux and is ignored outside it.
  # Prints each selected line whole (name='definition'), as fzf shows it.
  # rg only colors names: --no-config keeps ~/.ripgreprc's line/column
  # numbers and long-line truncation out of the list.
  local sel
  sel=$( alias | \
         rg --no-config --color=always '^[^=]+' | \
         fzf --tmux --ansi --reverse --cycle --height=90% --query="${1:-}" --multi --select-1 --exit-0 ) || return 1

  print -r -- "$sel"
}
