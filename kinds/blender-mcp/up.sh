#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
src=https://projects.blender.org/lab/blender_mcp.git
ver=$FITOUT_PARAM_VERSION
blender=(flatpak run --command=blender org.blender.Blender)

# The add-on, built from the tag. Built under the state folder because the
# Flatpak can't see the host's /tmp.
work=$st/build
rm -rf "$work"
trap 'rm -rf "$work"' EXIT
fitout run -- git clone -q --depth 1 --branch "$ver" "$src" "$work/src"
fitout run -- "${blender[@]}" -c extension build --source-dir "$work/src/addon/blender_mcp_addon" --output-dir "$work"
fitout run -- "${blender[@]}" -c extension install-file -r user_default -e "$work"/mcp-*.zip

# The add-on only starts its server with Blender's "Allow Online Access" on.
prefs='import bpy; p = bpy.context.preferences'
if [ ! -f "$st/online-access" ]; then
  "${blender[@]}" -b --python-expr "$prefs; print('ONLINE', p.system.use_online_access)" 2>/dev/null \
    | awk '$1 == "ONLINE" {print $2}' > "$st/online-access"
fi
fitout run -- "${blender[@]}" -b --python-expr "$prefs; p.system.use_online_access = True; bpy.ops.wm.save_userpref()"

# The server, on PATH as blender-mcp.
fitout run -- uv tool install --force "git+$src@$ver#subdirectory=mcp"

# Claude Code, for every project.
claude mcp remove -s user blender >/dev/null 2>&1 || true
fitout run -- claude mcp add -s user blender -- "$HOME/.local/bin/blender-mcp"
