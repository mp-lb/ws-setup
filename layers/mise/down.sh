#!/bin/bash
# Reverses up.sh using what it recorded.
#   down.sh               every layer, then mise itself
#   down.sh node gh       just these layers; mise stays
#   down.sh --dry-run     plan only
#   down.sh --yes         no confirmation
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$here/lib.sh"
source "$here/../../lib/plan.sh"
[ -d "$state" ] || { echo "mise layer is not up."; exit 0; }
plan_flag yes "$@" || plan_flag dry-run "$@" || require_terminal

wanted=()
for a in "$@"; do [[ "$a" == --* ]] || wanted+=("$a"); done

down_item() {  # down_item NAME: restore the previous default, remove new versions
  local dir="$items_state/$1" kind spec key prev v
  read -r kind spec < "$dir/spec"
  key=$(spec_key "$spec")
  prev=$(cat "$dir/previous-default" 2>/dev/null || true)
  if [ "$kind" != version ]; then
    if [ -n "$prev" ]; then
      "$mise_bin" use --global "$key@$prev"
    else
      "$mise_bin" unuse --global --no-prune "$key" || true
    fi
  fi
  while read -r v; do
    [ -n "$v" ] || continue
    grep -qxF "$v" "$dir/installed-before" 2>/dev/null ||
      "$mise_bin" uninstall "$key@$v" || true
  done < <(installed_versions "$key")
  rm -rf -- "$dir"
}

# Layers, last installed first.
mapfile -t names < <(items | awk '{print $2}' | tac)
for name in "${names[@]}"; do
  if [ ${#wanted[@]} -gt 0 ] && [[ ! " ${wanted[*]} " == *" $name "* ]]; then continue; fi
  if [ -d "$items_state/$name" ]; then plan_add down_item "$name"; fi
done
# Layers no longer in the list but still up.
for dir in "$items_state"/*/; do
  [ -d "$dir" ] || continue
  name=$(basename "$dir")
  [[ " ${names[*]} " == *" $name "* ]] && continue
  if [ ${#wanted[@]} -eq 0 ] || [[ " ${wanted[*]} " == *" $name "* ]]; then
    plan_add down_item "$name"
  fi
done

# mise itself, only when taking everything down.
if [ ${#wanted[@]} -eq 0 ]; then
  if [ -f "$state/absent-paths" ]; then
    # Deepest first, so a file goes before its folder.
    while read -r p; do
      if [ -e "$p" ] || [ -L "$p" ]; then plan_add rm -rf -- "$p"; fi
    done < <(sort -r "$state/absent-paths")
  fi
  plan_add rm -rf -- "$state"
fi

plan_run "$@"
if [ ${#wanted[@]} -eq 0 ]; then
  rmdir "$(dirname "$state")" "$(dirname "$(dirname "$state")")" 2>/dev/null || true
  echo "mise layer down. Log out and in again to drop its PATH entry."
fi
