#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
key="${FITOUT_PARAM_KEY:-~/.ssh/id_ed25519}"; key="${key/#\~/$HOME}"
hosts="$HOME/.ssh/known_hosts"
rewrite='url.git@github.com:.insteadOf'

# Record first, once: what exists already.
if [ ! -f "$st/recorded" ]; then
  [ -d "$HOME/.ssh" ] || touch "$st/created-ssh-dir"
  [ -e "$key" ] || touch "$st/created-key"
  [ -e "$hosts" ] || touch "$st/created-known-hosts"
  [ -e "$HOME/.gitconfig" ] || touch "$st/created-gitconfig"
  git config --global --get-all "$rewrite" > "$st/old-rewrite" || true
  touch "$st/recorded"
fi

[ -d "$HOME/.ssh" ] || fitout run -- mkdir -m 700 "$HOME/.ssh"
[ -e "$key" ] || fitout run -- ssh-keygen -q -t ed25519 -N "" -C "$(id -un)@$(hostname)" -f "$key"

# GitHub's host keys, as its API publishes them.
curl -fsSL https://api.github.com/meta |
  python3 -I -c 'import json,sys; [print("github.com " + k) for k in json.load(sys.stdin)["ssh_keys"]]' > "$st/github-hosts"
[ -s "$st/github-hosts" ] || { echo "GitHub's API gave no host keys" >&2; exit 1; }
touch "$hosts"; chmod 644 "$hosts"
while read -r line; do
  if ! grep -qxF "$line" "$hosts"; then
    echo "$line" >> "$st/added-hosts"
    printf '%s\n' "$line" >> "$hosts"
  fi
done < "$st/github-hosts"

if ! git config --global --get-all "$rewrite" | grep -qxF https://github.com/; then
  fitout run -- git config --global --add "$rewrite" https://github.com/
fi

# ssh -T always exits 1 (GitHub gives no shell), so read its message instead.
reply=$(ssh -o BatchMode=yes -i "$key" -T git@github.com 2>&1 || true)
if [[ $reply != *"successfully authenticated"* ]]; then
  fitout finish "Add your SSH key to GitHub: paste the output of 'cat $key.pub' at https://github.com/settings/ssh/new"
fi
