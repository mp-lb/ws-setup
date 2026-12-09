#!/bin/bash
while read -r key value; do
  [ -n "$key" ] || continue
  [ "$(voxtype config get "$key" 2>/dev/null)" = "$value" ] || { echo down; exit 0; }
done <<< "$FITOUT_PARAM_SET"
echo up
