#!/bin/bash
# Fresh machine: installs Fitout, then runs the two setup steps.
#   fitout apply --file fitout.yaml   desktop apps (Flatpak)
#   layers/choose.sh                  choose layers and bring them up
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
export PATH="$HOME/.local/bin:$PATH"

if ! command -v fitout >/dev/null; then
  curl -fsSL https://raw.githubusercontent.com/mp-lb/fitout/main/install.sh | sh
fi

fitout apply --file fitout.yaml
layers/choose.sh
