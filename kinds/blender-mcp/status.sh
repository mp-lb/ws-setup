#!/bin/bash
compgen -G "$HOME/.var/app/org.blender.Blender/config/blender/*/extensions/user_default/mcp" >/dev/null \
  && test -x "$HOME/.local/bin/blender-mcp" && claude mcp get blender >/dev/null 2>&1 && echo up || echo down
