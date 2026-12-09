#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
targets=("$HOME/.claude/CLAUDE.md" "$HOME/.codex/AGENTS.md")
for i in "${!targets[@]}"; do
  t=${targets[$i]}
  if [ -f "$st/old-$i" ]; then
    fitout run -- cp -p "$st/old-$i" "$t"
  elif [ -f "$st/absent-$i" ] && [ -e "$t" ]; then
    fitout run -- rm -f "$t"
  fi
done
if [ -f "$st/created-dirs" ]; then
  while read -r d; do
    [ -d "$d" ] && [ -z "$(ls -A "$d")" ] && fitout run -- rmdir "$d"
  done < "$st/created-dirs"
fi
true
