#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
user=$(id -un)
prev=$(cat "$st/previous-shell" 2>/dev/null || true)
if [ -n "$prev" ] && [ "$(getent passwd "$user" | cut -d: -f7)" != "$prev" ]; then
  fitout run -- sudo usermod --shell "$prev" "$user"
  fitout finish --logout "Log out and back in to get your previous login shell back."
fi
for f in zshrc zshenv; do
  rc="$HOME/.$f"
  [ -f "$rc" ] || continue
  if grep -Fq '# >>> fitout zsh >>>' "$rc"; then
    fitout run -- sed -i '/^# >>> fitout zsh >>>$/,/^# <<< fitout zsh <<<$/d' "$rc"
  fi
  if [ -f "$st/created-$f" ] && ! grep -q '[^[:space:]]' "$rc"; then fitout run -- rm -f "$rc"; fi
done
if [ -f "$st/added-oh-my-zsh" ] && [ -e "$HOME/.oh-my-zsh" ]; then fitout run -- rm -rf "$HOME/.oh-my-zsh"; fi
if [ -f "$st/no-zcompdump" ]; then rm -f "$HOME"/.zcompdump*; fi
if [ -f "$st/added-zsh" ] && rpm -q zsh >/dev/null 2>&1; then fitout run -- sudo dnf remove -y zsh; fi
if [ -f "$HOME/.zsh_history" ]; then
  fitout finish "Kept ~/.zsh_history (your command history); delete it for a clean slate."
fi
