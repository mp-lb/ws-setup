#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
. "$(dirname "$0")/lib.sh"
python="$install/ComfyUI/.venv/bin/python"
[ -x "$python" ] || { echo "no Comfy Desktop install at $install (start it once to make its .venv)" >&2; exit 1; }

# Record first, once: refuse to take over a folder this didn't make.
if [ ! -f "$st/recorded" ]; then
  if [ -e "$dest" ]; then echo "$dest already exists; leaving it alone" >&2; exit 1; fi
  touch "$st/recorded"
fi

[ -d "$dest/.git" ] || fitout run -- git clone --quiet "https://github.com/$FITOUT_PARAM_REPO" "$dest"
if [ -n "${FITOUT_PARAM_REF:-}" ]; then
  fitout run -- git -C "$dest" checkout --quiet "$FITOUT_PARAM_REF"
fi
if [ -f "$dest/requirements.txt" ]; then
  fitout run -- "$install/standalone-env/bin/uv" pip install --quiet \
    --python "$python" -r "$dest/requirements.txt"
fi
