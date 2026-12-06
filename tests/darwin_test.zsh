#!/usr/bin/env zsh -f
# Tests for zsh/dot-zsh/config.d/darwin.zsh. ssh-add is stubbed, so no agent
# is touched. Run with `make test`.

darwin="${0:A:h}/../zsh/dot-zsh/config.d/darwin.zsh"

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

typeset -a calls
agent_keys=0  # exit status of the stubbed `ssh-add -l`
ssh-add() {
    calls+=("$*")
    [[ $1 == -l ]] && return $agent_keys
    return 0
}

# --- local, agent has no keys ---

unset SSH_CONNECTION; calls=(); agent_keys=1
source "$darwin"
check "loads keychain keys when the agent is empty" test "${calls[-1]}" = "--apple-load-keychain"

# --- local, agent already has keys ---

calls=(); agent_keys=0
source "$darwin"
check "skips loading when the agent has keys" test "${(j:,:)calls}" = "-l"

# --- over SSH ---

SSH_CONNECTION="10.0.0.2 51234 10.0.0.1 22"; calls=(); agent_keys=2
source "$darwin"
check "never calls ssh-add over SSH" test ${#calls} -eq 0

(( failures == 0 )) || { print "$failures test(s) failed"; exit 1; }
