#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
id=$FITOUT_PARAM_ID
blender=(flatpak run --command=blender org.blender.Blender)
if compgen -G "$HOME/.var/app/org.blender.Blender/config/blender/*/extensions/blender_org/$id" >/dev/null; then
  fitout run -- "${blender[@]}" -c extension remove "blender_org.$id"
fi
if [ "$(cat "$st/had-repo" 2>/dev/null)" = no ]; then
  for d in "$HOME"/.var/app/org.blender.Blender/config/blender/*/extensions/blender_org; do
    [ -d "$d" ] && [ -z "$(ls -A "$d" | grep -v '^\.blender_ext$')" ] && fitout run -- rm -rf "$d"
  done
fi
true
