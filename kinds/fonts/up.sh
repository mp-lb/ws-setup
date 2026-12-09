#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
fonts="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
dest="$fonts/$FITOUT_PARAM_FOLDER"

# Record first, once: what exists already.
if [ ! -f "$st/recorded" ]; then
  [ -d "$fonts" ] || touch "$st/created-fonts-dir"
  if [ -e "$dest" ]; then echo "$dest already exists; leaving it alone" >&2; exit 1; fi
  touch "$st/recorded"
fi

zip="$st/source.zip"
gh api "repos/$FITOUT_PARAM_REPO/zipball${FITOUT_PARAM_REF:+/$FITOUT_PARAM_REF}" > "$zip"

tmp="$st/unpacked"
rm -rf "$tmp"
unzip -q "$zip" -d "$tmp"
rm -f "$zip"
mapfile -t files < <(find "$tmp" -type f -path "$tmp/$FITOUT_PARAM_FILES")
[ "${#files[@]}" -gt 0 ] || { rm -rf "$tmp"; echo "no files matching $FITOUT_PARAM_FILES in $FITOUT_PARAM_REPO" >&2; exit 1; }
[ -d "$dest" ] || fitout run -- mkdir -p "$dest"
fitout run -- install -m 644 "${files[@]}" "$dest/"
rm -rf "$tmp"
# Note the cache files this adds, so down can remove them.
cache="${XDG_CACHE_HOME:-$HOME/.cache}/fontconfig"
before=$(ls -A "$cache" 2>/dev/null || true)
fitout run -- fc-cache -f "$dest"
# shellcheck disable=SC2012 # cache names are hex
comm -13 <(printf '%s\n' "$before" | sort) <(ls -A "$cache" 2>/dev/null | sort) >> "$st/added-cache"
