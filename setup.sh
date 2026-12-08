#!/bin/bash
# Sets up this machine from fitout.yaml in one go: installs Fitout if it's
# missing, then `fitout install`, which asks every question first (which
# layers, the admin password once), runs unattended, and ends with anything
# left for you (add your SSH key to GitHub, log out and back in).
#
#   ./setup.sh             everything (first run: choose layers)
#   ./setup.sh --dry-run   show the plan, change nothing
#   ./setup.sh --only zsh  any other fitout install flags
#
# FITOUT=/path/to/fitout uses that binary instead (e.g. a local build).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
export PATH="$HOME/.local/bin:$PATH"

fitout=${FITOUT:-fitout}
# Fitout before 1.0 can't read this manifest.
old() { "$fitout" --version 2>/dev/null | grep -qE '(^| )v?0\.'; }
if ! command -v "$fitout" >/dev/null || { [ -z "${FITOUT:-}" ] && old; }; then
  echo "Installing the latest Fitout to ~/.local/bin."
  curl -fsSL https://raw.githubusercontent.com/mp-lb/fitout/main/install.sh | sh
  fitout=fitout
fi
exec "$fitout" install --file fitout.yaml "$@"
