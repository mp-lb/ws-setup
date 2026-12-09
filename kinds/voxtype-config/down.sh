#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
dir=$HOME/.config/voxtype
conf=$dir/config.toml
if [ -f "$st/old-config.toml" ]; then
  fitout run -- cp -p "$st/old-config.toml" "$conf"
elif [ -e "$conf" ]; then
  fitout run -- rm -f "$conf"
fi
if [ -f "$st/old-config.toml.bak" ]; then
  fitout run -- cp -p "$st/old-config.toml.bak" "$conf.bak"
elif [ -e "$conf.bak" ]; then
  fitout run -- rm -f "$conf.bak"
fi
# The daemon makes this folder (empty) whenever it starts, so remove it when empty.
if [ -d "$dir" ] && [ -z "$(ls -A "$dir")" ]; then fitout run -- rmdir "$dir"; fi
if systemctl --user is-active -q voxtype; then fitout run -- systemctl --user restart voxtype; fi
