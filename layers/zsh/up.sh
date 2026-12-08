#!/bin/bash
# Installs zsh, Oh My Zsh and this repo's zsh config, and makes zsh the login
# shell. Records each change in $state first, so down.sh can reverse exactly it.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
state="${XDG_STATE_HOME:-$HOME/.local/state}/ws-setup/layers/zsh"
mkdir -p "$state"

# zsh writes completion caches to ~/.zcompdump*; down removes them only if
# none existed before this layer.
if [ ! -f "$state/zcompdump-absent" ] && [ ! -f "$state/zcompdump-present" ]; then
  if compgen -G "$HOME/.zcompdump*" >/dev/null; then
    touch "$state/zcompdump-present"
  else
    touch "$state/zcompdump-absent"
  fi
fi

if ! command -v zsh >/dev/null; then
  echo "Installing zsh (dnf, needs sudo)."
  rpm -qa | sort > "$state/rpm-before"
  sudo dnf install -y zsh
  # Exactly the packages this install added, dependencies included.
  rpm -qa | sort | comm -13 "$state/rpm-before" - > "$state/added-packages"
  rm "$state/rpm-before"
fi

if [ ! -e "$HOME/.oh-my-zsh" ]; then
  echo "Installing Oh My Zsh to ~/.oh-my-zsh."
  touch "$state/installed-oh-my-zsh"
  git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
fi

for name in zshenv zshrc; do
  rc="$HOME/.$name"
  if grep -Fq '# >>> ws-setup >>>' "$rc" 2>/dev/null; then
    continue
  fi
  if [ -s "$rc" ] && [ -n "$(tail -c1 "$rc")" ]; then
    echo "$rc doesn't end with a newline; add one and rerun." >&2
    exit 1
  fi
  echo "Adding the ws-setup block to $rc."
  printf '# >>> ws-setup >>>\nsource %q\n# <<< ws-setup <<<\n' "$here/$name" >> "$rc"
done

current=$(getent passwd "$(id -un)" | cut -d: -f7)
zsh_path=$(command -v zsh)
if [ "$current" != "$zsh_path" ]; then
  echo "Changing login shell from $current to $zsh_path (needs sudo)."
  [ -f "$state/previous-login-shell" ] || printf '%s\n' "$current" > "$state/previous-login-shell"
  sudo usermod --shell "$zsh_path" "$(id -un)"
fi

echo "zsh layer up. Open a new terminal (log out and in for the login shell)."
