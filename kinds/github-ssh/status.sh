#!/bin/bash
# up when git rewrites GitHub URLs to SSH and SSH to GitHub works.
key="${FITOUT_PARAM_KEY:-~/.ssh/id_ed25519}"; key="${key/#\~/$HOME}"
if git config --global --get-all url.git@github.com:.insteadOf 2>/dev/null | grep -qxF https://github.com/ &&
   ssh -o BatchMode=yes -i "$key" -T git@github.com 2>&1 | grep -q 'successfully authenticated'; then
  echo up
else
  echo down
fi
