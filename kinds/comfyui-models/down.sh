#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
while IFS= read -r f; do
  for p in "$f" "$f.part"; do
    if [ -e "$p" ]; then fitout run -- rm -f -- "$p"; fi
  done
done < <(cat "$st/copied" 2>/dev/null)
# Folders up created, deepest first, only if nothing else is in them now.
while IFS= read -r d; do
  if [ -d "$d" ] && [ -z "$(ls -A "$d")" ]; then fitout run -- rmdir -- "$d"; fi
done < <(sort -r "$st/created-dirs" 2>/dev/null)
