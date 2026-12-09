#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
blender=(flatpak run --command=blender org.blender.Blender)
if [ "$(cat "$st/online-access" 2>/dev/null)" = False ]; then
  prefs='import bpy; p = bpy.context.preferences'
  fitout run -- "${blender[@]}" -b --python-expr "$prefs; p.system.use_online_access = False; bpy.ops.wm.save_userpref()"
fi
if claude mcp get blender >/dev/null 2>&1; then fitout run -- claude mcp remove -s user blender; fi
if uv tool list 2>/dev/null | grep -q '^blender-mcp '; then fitout run -- uv tool uninstall blender-mcp; fi
if compgen -G "$HOME/.var/app/org.blender.Blender/config/blender/*/extensions/user_default/mcp" >/dev/null; then
  fitout run -- "${blender[@]}" -c extension remove user_default.mcp
fi
