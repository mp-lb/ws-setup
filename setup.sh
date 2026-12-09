#!/bin/bash
# Installs Fitout if it's missing, then brings up everything in fitout.yaml.
# Works from a clone (./setup.sh) or straight from GitHub on a new machine,
# where it first clones ws-setup into ~/Work/ws-setup:
#   bash <(curl -fsSL https://raw.githubusercontent.com/mp-lb/ws-setup/main/setup.sh)
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]:-.}")" && pwd)
if [ ! -f "$here/fitout.yaml" ]; then
  repo=$HOME/Work/ws-setup
  [ -d "$repo/.git" ] || git clone https://github.com/mp-lb/ws-setup.git "$repo"
  # Piped from curl, stdin is the script: answer questions from the terminal.
  if [ ! -t 0 ] && { : </dev/tty; } 2>/dev/null; then exec bash "$repo/setup.sh" "$@" </dev/tty; fi
  exec bash "$repo/setup.sh" "$@"
fi
cd "$here"
export PATH="$HOME/.local/bin:$PATH"
command -v fitout >/dev/null || curl -fsSL https://raw.githubusercontent.com/mp-lb/fitout/main/install.sh | sh
exec fitout install --file fitout.yaml "$@"
