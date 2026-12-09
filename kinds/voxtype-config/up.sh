#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
dir=$HOME/.config/voxtype
conf=$dir/config.toml
if [ ! -f "$st/recorded" ]; then
  [ -d "$dir" ] || touch "$st/created-dir"
  [ -e "$conf" ] && cp -p "$conf" "$st/old-config.toml"
  # `voxtype config set` leaves config.toml.bak beside it.
  [ -e "$conf.bak" ] && cp -p "$conf.bak" "$st/old-config.toml.bak"
  touch "$st/recorded"
fi
if [ ! -e "$conf" ]; then
  fitout run -- mkdir -p "$dir"
  fitout run -- cp /etc/voxtype/config.toml "$conf"
fi
while read -r key value; do
  [ -n "$key" ] && fitout run -- voxtype config set "$key" "$value"
done <<< "$FITOUT_PARAM_SET"
if systemctl --user is-active -q voxtype; then fitout run -- systemctl --user restart voxtype; fi
