#!/bin/bash
set -euo pipefail
export PATH="$HOME/.local/share/npm-global/bin:$HOME/.local/share/mise/shims:$PATH"
st=$FITOUT_STATE
targets=("$HOME/.claude/CLAUDE.md" "$HOME/.codex/AGENTS.md")

# Record first, once: what was there before.
if [ ! -f "$st/recorded" ]; then
  for i in "${!targets[@]}"; do
    t=${targets[$i]}
    if [ -e "$t" ]; then cp -p "$t" "$st/old-$i"; else touch "$st/absent-$i"; fi
    [ -d "$(dirname "$t")" ] || dirname "$t" >> "$st/created-dirs"
  done
  touch "$st/recorded"
fi

fm read "$FITOUT_PARAM_DOC" --store "$FITOUT_PARAM_STORE" > "$st/instructions.md"
grep -q '[^[:space:]]' "$st/instructions.md" || { echo "Forum returned empty instructions; nothing changed" >&2; exit 1; }
for t in "${targets[@]}"; do
  [ -d "$(dirname "$t")" ] || fitout run -- mkdir -p "$(dirname "$t")"
  fitout run -- cp "$st/instructions.md" "$t"
done
