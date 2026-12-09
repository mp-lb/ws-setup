#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
bin=$HOME/.local/bin/claude
if [ -f "$st/added-bin" ] && [ -e "$bin" -o -L "$bin" ]; then fitout run -- rm -f "$bin"; fi
