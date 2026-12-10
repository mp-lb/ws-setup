#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
from="${FITOUT_PARAM_FROM/#\~/$HOME}"
to="${FITOUT_PARAM_TO/#\~/$HOME}"
[ -d "$from" ] || { echo "no models folder at $from (is the drive plugged in?)" >&2; exit 1; }

wanted() {
  local type=$1
  if [ -n "${FITOUT_PARAM_ONLY:-}" ] && [[ " $FITOUT_PARAM_ONLY " != *" $type "* ]]; then return 1; fi
  [[ " ${FITOUT_PARAM_EXCEPT:-} " != *" $type "* ]]
}

touch "$st/copied" "$st/created-dirs"
while IFS= read -r -d '' file; do
  rel=${file#"$from"/}
  wanted "${rel%%/*}" || continue
  target="$to/$rel"
  if [ -e "$target" ]; then
    cmp -s "$file" "$target" || echo "$target differs from $file; leaving it alone" >&2
    continue
  fi
  # Record each folder before making it, so down can remove it.
  dir=$(dirname "$target")
  missing=()
  while [ ! -d "$dir" ]; do missing=("$dir" "${missing[@]}"); dir=$(dirname "$dir"); done
  for d in "${missing[@]}"; do echo "$d" >> "$st/created-dirs"; fitout run -- mkdir -- "$d"; done
  echo "$target" >> "$st/copied"
  fitout run -- cp -- "$file" "$target.part"
  fitout run -- mv -- "$target.part" "$target"
done < <(find "$from" -mindepth 2 -type f -print0 | sort -z)
touch "$st/done"
