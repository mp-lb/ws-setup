#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
bin=$HOME/.local/bin/claude
[ -f "$st/recorded" ] || { [ -e "$bin" ] || touch "$st/added-bin"; touch "$st/recorded"; }
if [ ! -x "$bin" ]; then
  fitout run -- bash -c 'curl -fsSL https://claude.ai/install.sh | bash'
fi
"$bin" --version
