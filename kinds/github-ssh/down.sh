#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
key="${FITOUT_PARAM_KEY:-~/.ssh/id_ed25519}"; key="${key/#\~/$HOME}"
hosts="$HOME/.ssh/known_hosts"
rewrite='url.git@github.com:.insteadOf'

if ! grep -qxF https://github.com/ "$st/old-rewrite" 2>/dev/null; then
  fitout run -- git config --global --fixed-value --unset-all "$rewrite" https://github.com/ || true
fi
# git leaves an empty [url ...] header behind; drop it if nothing else is in the file.
# Shared with other steps: an empty file is the same as none, whoever made it.
if [ -f "$HOME/.gitconfig" ] && [ -z "$(git config --global --list 2>/dev/null)" ]; then
  fitout run -- rm -f "$HOME/.gitconfig"
fi

if [ -f "$st/added-hosts" ] && [ -f "$hosts" ]; then
  grep -vxF -f "$st/added-hosts" "$hosts" > "$st/hosts.tmp" || true
  cat "$st/hosts.tmp" > "$hosts"; rm "$st/hosts.tmp"
fi
if [ -f "$st/created-known-hosts" ] && [ -f "$hosts" ] && [ ! -s "$hosts" ]; then
  fitout run -- rm -f "$hosts"
fi
if [ -f "$st/created-key" ]; then
  fitout run -- rm -f "$key" "$key.pub"
  fitout finish "Remove the deleted SSH key from https://github.com/settings/keys"
fi
if [ -f "$st/created-ssh-dir" ] && [ -d "$HOME/.ssh" ] && [ -z "$(ls -A "$HOME/.ssh")" ]; then
  fitout run -- rmdir "$HOME/.ssh"
fi
