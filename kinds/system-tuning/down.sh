#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
. "$(dirname "$0")/files.sh"

for entry in "${files[@]}"; do
  path=${entry%%|*}
  if sudo test -e "$path"; then fitout run -- sudo rm -f "$path"; fi
done
while read -r dir; do
  if [ -n "$dir" ] && sudo test -d "$dir" && [ -z "$(sudo ls -A "$dir")" ]; then
    fitout run -- sudo rmdir "$dir"
  fi
done < <(cat "$st/created-dirs" 2>/dev/null)
while read -r key value; do
  [ -n "$key" ] && fitout run -- sudo sysctl -q -w "$key=$value"
done < <(cat "$st/old-values" 2>/dev/null)

fitout run -- sudo systemctl daemon-reload
fitout run -- sudo systemctl restart systemd-oomd
fitout run -- systemctl --user daemon-reload
