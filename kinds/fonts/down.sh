#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
fonts="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
dest="$fonts/$FITOUT_PARAM_FOLDER"
[ -d "$dest" ] && fitout run -- rm -rf "$dest"
if [ -f "$st/created-fonts-dir" ] && [ -d "$fonts" ] && [ -z "$(ls -A "$fonts")" ]; then
  fitout run -- rmdir "$fonts"
fi
cache="${XDG_CACHE_HOME:-$HOME/.cache}/fontconfig"
if [ -f "$st/added-cache" ]; then
  while read -r f; do
    if [ -n "$f" ] && { [ -e "$cache/$f" ] || [ -L "$cache/$f" ]; }; then
      fitout run -- rm -f "$cache/$f"
    fi
  done < "$st/added-cache"
fi
# No fc-cache here: a full rebuild writes a cache for every font on the
# system. Fontconfig skips the removed folder on its own.
