#!/bin/bash
# Installs mise, then the layers in artifacts/mise/layers.txt.
#   up.sh                 every layer in the list
#   up.sh node gh         just these (mise itself comes first if needed)
#   up.sh --dry-run       plan only
#   up.sh --yes           no confirmation
# A layer that is already up is skipped. Needs no root.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$here/lib.sh"
source "$here/../../lib/plan.sh"
plan_flag yes "$@" || plan_flag dry-run "$@" || require_terminal

wanted=()
for a in "$@"; do [[ "$a" == --* ]] || wanted+=("$a"); done

# --- mise itself -----------------------------------------------------------
up_mise() {
  local release tag url sha tmp
  release=$(curl -fsSL https://api.github.com/repos/jdx/mise/releases/latest)
  read -r tag url sha < <(python3 -I -c '
import json, sys
r = json.load(sys.stdin)
name = "mise-%s-linux-x64" % r["tag_name"]
a = next(a for a in r["assets"] if a["name"] == name)
print(r["tag_name"], a["browser_download_url"], a["digest"].removeprefix("sha256:"))
' <<< "$release")

  mkdir -p "$state"
  for p in "${mise_paths[@]}"; do
    if [ ! -e "$p" ] && [ ! -L "$p" ]; then echo "$p"; fi
  done > "$state/absent-paths"

  tmp=$(mktemp)
  curl -fsSL -o "$tmp" "$url"
  if [ "$(sha256sum < "$tmp" | cut -d ' ' -f 1)" != "$sha" ]; then
    rm -f "$tmp"
    echo "mise $tag: checksum does not match GitHub's. Nothing installed." >&2
    exit 1
  fi
  mkdir -p "$(dirname "$mise_bin")"
  install -m 755 "$tmp" "$mise_bin"
  rm -f "$tmp"

  # Shims on PATH for the whole login session (terminals and GUI apps alike),
  # from the next login.
  mkdir -p "$(dirname "$env_file")"
  echo 'PATH=${HOME}/.local/share/mise/shims:${PATH}' > "$env_file"
  echo "mise $tag installed (sha256 checked)."
}

# --- one layer from the list ----------------------------------------------
up_item() {  # up_item KIND NAME SPEC
  local kind=$1 name=$2 spec=$3 key dir
  key=$(spec_key "$spec")
  dir="$items_state/$name"
  mkdir -p "$dir"
  echo "$kind $spec" > "$dir/spec"
  # Record before changing: the previous default and what was installed.
  global_value "$key" > "$dir/previous-default"
  installed_versions "$key" > "$dir/installed-before"

  if [ "$kind" = version ]; then
    "$mise_bin" install "$spec"
  else
    "$mise_bin" use --global "$spec"
  fi
  touch "$dir/up"
}

# --- plan ------------------------------------------------------------------
if [ ! -x "$mise_bin" ] || [ ! -f "$state/absent-paths" ]; then
  plan_add up_mise
fi
found=()
while read -r kind name spec; do
  if [ ${#wanted[@]} -gt 0 ] && [[ ! " ${wanted[*]} " == *" $name "* ]]; then continue; fi
  found+=("$name")
  if [ -f "$items_state/$name/up" ]; then
    echo "$name: already up. Skipping."
    continue
  fi
  plan_add up_item "$kind" "$name" "$spec"
done < <(items)
for w in "${wanted[@]}"; do
  [[ " ${found[*]} " == *" $w "* ]] || { echo "$w is not in $list" >&2; exit 1; }
done

plan_run "$@"
echo "Done. New logins get mise's shims on PATH; this shell: export PATH=\"$HOME/.local/share/mise/shims:\$PATH\""
