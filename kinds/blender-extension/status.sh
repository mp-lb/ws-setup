#!/bin/bash
compgen -G "$HOME/.var/app/org.blender.Blender/config/blender/*/extensions/blender_org/$FITOUT_PARAM_ID" >/dev/null \
  && echo up || echo down
