#!/bin/bash
# Reinstalls everything up.sh removed. Shows the plan and asks once.
#   down.sh             plan, confirm, run
#   down.sh --dry-run   plan only
#   down.sh --yes       no confirmation
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
state="${XDG_STATE_HOME:-$HOME/.local/state}/ws-setup/layers/gnome-apps"
source "$here/../../lib/plan.sh"
[ -d "$state" ] || { echo "gnome-apps layer is not up."; exit 0; }
plan_flag yes "$@" || plan_flag dry-run "$@" || require_terminal

# Reinstalled by name (latest version), including the dependencies that were
# removed with the apps. dnf may record them as installed by you rather than
# as dependencies; the packages themselves are the same.
missing=()
if [ -s "$state/removed-packages" ]; then
  while read -r pkg; do
    rpm -q "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
  done < "$state/removed-packages"
fi
if [ ${#missing[@]} -gt 0 ]; then
  plan_add sudo dnf install -y "${missing[@]}"
fi

plan_add rm -rf -- "$state"
plan_run "$@"
rmdir "$(dirname "$state")" "$(dirname "$(dirname "$state")")" 2>/dev/null || true
echo "gnome-apps layer down."
