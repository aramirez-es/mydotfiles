# Desktop sessions and agent forwarding already provide an agent. Elsewhere
# (e.g. a server reached over ssh), share one between shells so the key's
# passphrase is asked once per boot.
if [ -z "$SSH_AUTH_SOCK" ] && [ -d "$HOME/.ssh" ]; then
  export SSH_AUTH_SOCK="$HOME/.ssh/agent.sock"
  ssh-add -l >/dev/null 2>&1
  if [ $? -eq 2 ]; then # 2 = no agent reachable
    rm -f "$SSH_AUTH_SOCK"
    eval "$(ssh-agent -s -a "$SSH_AUTH_SOCK")" >/dev/null
  fi
fi
