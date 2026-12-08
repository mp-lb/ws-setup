#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
missing=()
while read -r pkg; do
  [ -n "$pkg" ] || continue
  rpm -q "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
done < "$st/removed-packages"
[ ${#missing[@]} -eq 0 ] || fitout run -- sudo dnf install -y "${missing[@]}"
