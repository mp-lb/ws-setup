#!/bin/bash
# Asks about every layer first, then unlocks sudo once and brings each chosen
# layer up or down. A layer is any folder here with up.sh and down.sh; it is
# up while ~/.local/state/ws-setup/layers/<name>/ exists.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
state_root="${XDG_STATE_HOME:-$HOME/.local/state}/ws-setup/layers"
source ../lib/plan.sh
require_terminal

# 1. Ask everything.
ups=()
downs=()
for dir in */; do
  name=${dir%/}
  if [ ! -x "$name/up.sh" ] || [ ! -x "$name/down.sh" ]; then continue; fi
  if [ -d "$state_root/$name" ]; then
    read -r -p "Layer '$name' is up. Keep it? [Y/n] " reply
    if [[ "$reply" == [Nn]* ]]; then downs+=("$name"); fi
  else
    read -r -p "Bring up layer '$name'? [y/N] " reply
    if [[ "$reply" == [Yy]* ]]; then ups+=("$name"); fi
  fi
done

if [ ${#ups[@]} -eq 0 ] && [ ${#downs[@]} -eq 0 ]; then
  echo "Nothing to change."
  exit 0
fi
echo "Down: ${downs[*]:-none}. Up: ${ups[*]:-none}."

# 2. Unlock sudo once and keep it unlocked until this script exits, so no
#    layer prompts for a password partway through.
sudo -v
while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done 2>/dev/null &
keepalive=$!
trap 'kill "$keepalive" 2>/dev/null' EXIT

# 3. Run. Downs first, then ups.
for name in "${downs[@]}"; do ./"$name"/down.sh; done
for name in "${ups[@]}"; do ./"$name"/up.sh; done
