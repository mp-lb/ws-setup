#!/bin/bash
set -euo pipefail
. "$(dirname "$0")/lib.sh"
if [ -e "$dest" ]; then fitout run -- rm -rf -- "$dest"; fi
