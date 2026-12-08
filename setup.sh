#!/bin/bash
# Installs Fitout if it's missing, then brings up everything in fitout.yaml.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
export PATH="$HOME/.local/bin:$PATH"
command -v fitout >/dev/null || curl -fsSL https://raw.githubusercontent.com/mp-lb/fitout/main/install.sh | sh
exec fitout install --file fitout.yaml "$@"
