#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
# Files first, then folders deepest first, only if empty.
sort -r "$st/added" | while read -r p; do
  if [ -f "$p" ] || [ -L "$p" ]; then fitout run -- rm -f "$p"; fi
done
sort -r "$st/added" | while read -r p; do
  if [ -d "$p" ] && [ -z "$(ls -A "$p")" ]; then fitout run -- rmdir "$p"; fi
done
