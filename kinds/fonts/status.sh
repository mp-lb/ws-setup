#!/bin/bash
# up when the font folder has files.
dest="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/$FITOUT_PARAM_FOLDER"
[ -n "$(ls -A "$dest" 2>/dev/null)" ] && echo up || echo down
