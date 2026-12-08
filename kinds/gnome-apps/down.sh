#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
missing=()
while read -r pkg; do
  [ -n "$pkg" ] || continue
  rpm -q "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
done < "$st/removed-packages"
[ ${#missing[@]} -eq 0 ] || fitout run -- sudo dnf install -y "${missing[@]}"
# Mark what came back the way it was installed before, so dependencies stay
# dependencies (removable with their apps) instead of becoming user-installed.
if [ ${#missing[@]} -gt 0 ] && [ -s "$st/reasons" ]; then
  for reason in Dependency Weak; do
    pkgs=$(awk -v r="$reason" '$2 == r {print $1}' "$st/reasons" | grep -xF -f <(printf '%s\n' "${missing[@]}") || true)
    [ -z "$pkgs" ] || fitout run -- sudo dnf5 mark "$( [ $reason = Weak ] && echo weak || echo dependency )" $pkgs
  done
  while read -r pkg group; do
    printf '%s\n' "${missing[@]}" | grep -qxF "$pkg" && fitout run -- sudo dnf5 mark group "$group" "$pkg"
  done < <(awk 'NR==FNR {r[$1]=$2; next} r[$1] == "Group"' "$st/reasons" "$st/groups")
fi
