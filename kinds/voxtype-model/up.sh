#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
data=${XDG_DATA_HOME:-$HOME/.local/share}/voxtype
if [ ! -f "$st/recorded" ]; then
  # Everything under Voxtype's data folder before, so down removes only what's new.
  find "$data" 2>/dev/null | sort > "$st/before" || true
  [ -d "$data" ] || touch "$st/created-data"
  touch "$st/recorded"
fi
fitout run -- voxtype setup --download --model "$FITOUT_PARAM_MODEL" --no-post-install
find "$data" | sort | comm -13 "$st/before" - > "$st/added"
