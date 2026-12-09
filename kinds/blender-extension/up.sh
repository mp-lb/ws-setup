#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
id=$FITOUT_PARAM_ID
blender=(flatpak run --command=blender org.blender.Blender)

# Note whether the extensions.blender.org listing was synced before, so down
# only removes it if this layer made it.
if [ ! -f "$st/had-repo" ]; then
  if compgen -G "$HOME/.var/app/org.blender.Blender/config/blender/*/extensions/blender_org" >/dev/null; then
    echo yes > "$st/had-repo"
  else
    echo no > "$st/had-repo"
  fi
fi
fitout run -- "${blender[@]}" -c extension install --sync --enable "$id"
