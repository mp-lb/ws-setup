#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
missing=()
while read -r pkg; do
  [ -n "$pkg" ] || continue
  rpm -q "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
done < "$st/removed-packages"
[ ${#missing[@]} -eq 0 ] || fitout run -- sudo dnf install -y "${missing[@]}"
# Mark recorded packages the way they were installed before, so dependencies
# stay dependencies (removable with their apps) instead of becoming
# user-installed. Runs every time, so a rerun finishes an interrupted down.
[ -s "$st/reasons" ] || exit 0
now=$(dnf5 repoquery --installed --qf '%{name} %{reason}\n' $(cut -d ' ' -f 1 "$st/reasons") 2>/dev/null)
for reason in Dependency Weak; do
  pkgs=$(awk -v r="$reason" 'NR==FNR {if ($2 == r) want[$1]=1; next} ($1 in want) && $2 != r {print $1}' "$st/reasons" <(echo "$now") | sort -u)
  [ -z "$pkgs" ] || fitout run -- sudo dnf5 mark -y "$( [ $reason = Weak ] && echo weak || echo dependency )" $pkgs
done
while read -r pkg group; do
  echo "$now" | grep -qx "$pkg Group" || fitout run -- sudo dnf5 mark -y group "$group" "$pkg"
done < <(awk 'NR==FNR {r[$1]=$2; next} r[$1] == "Group"' "$st/reasons" "$st/groups")
