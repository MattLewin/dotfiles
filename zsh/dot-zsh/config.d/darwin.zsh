# Load keychain keys into the agent, except over SSH: the session isn't using
# this Mac's agent (Termius has none), so there's nothing to load them into.
if [[ -z $SSH_CONNECTION ]] && ! ssh-add -l >/dev/null 2>&1; then
    ssh-add --apple-load-keychain
fi
