#!/bin/bash
# Reverses up.sh using what it recorded. Safe to run more than once.
set -euo pipefail
state="${XDG_STATE_HOME:-$HOME/.local/state}/ws-setup/layers/zsh"
[ -d "$state" ] || { echo "zsh layer is not up."; exit 0; }

if [ -f "$state/previous-login-shell" ]; then
  previous=$(cat "$state/previous-login-shell")
  echo "Restoring login shell to $previous (needs sudo)."
  sudo usermod --shell "$previous" "$(id -un)"
  rm "$state/previous-login-shell"
fi

for name in zshenv zshrc; do
  rc="$HOME/.$name"
  [ -f "$rc" ] || continue
  if grep -Fq '# >>> ws-setup >>>' "$rc"; then
    echo "Removing the ws-setup block from $rc."
    sed -i '/^# >>> ws-setup >>>$/,/^# <<< ws-setup <<<$/d' "$rc"
  fi
  if ! grep -q '[^[:space:]]' "$rc"; then
    echo "Deleting $rc (empty)."
    rm "$rc"
  fi
done

if [ -f "$state/installed-oh-my-zsh" ]; then
  echo "Removing ~/.oh-my-zsh."
  rm -rf "$HOME/.oh-my-zsh"
  rm "$state/installed-oh-my-zsh"
fi

if [ -s "$state/added-packages" ]; then
  echo "Removing packages this layer added (needs sudo): $(tr '\n' ' ' < "$state/added-packages")"
  # Remove exactly the recorded packages, nothing dnf considers "unused".
  xargs -a "$state/added-packages" sudo dnf remove -y --setopt=clean_requirements_on_remove=False
fi
rm -f "$state/added-packages" "$state/rpm-before"

if [ -f "$state/zcompdump-absent" ]; then
  rm -f "$HOME"/.zcompdump*
fi
rm -f "$state/zcompdump-absent" "$state/zcompdump-present"

if [ -f "$HOME/.zsh_history" ]; then
  echo "Kept ~/.zsh_history (your command history). Delete it for a clean slate."
fi

rmdir "$state"
rmdir "$(dirname "$state")" "$(dirname "$(dirname "$state")")" 2>/dev/null || true
echo "zsh layer down."
