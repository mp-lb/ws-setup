#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
config="$FITOUT_MANIFEST_DIR/$FITOUT_PARAM_CONFIG"
user=$(id -un)
for f in zshrc zshenv; do [ -f "$config/$f" ] || { echo "$config/$f is missing" >&2; exit 1; }; done

# Record first, once.
if [ ! -f "$st/recorded" ]; then
  rpm -q zsh >/dev/null 2>&1 || touch "$st/added-zsh"
  [ -e "$HOME/.oh-my-zsh" ] || touch "$st/added-oh-my-zsh"
  getent passwd "$user" | cut -d: -f7 > "$st/previous-shell"
  for f in zshrc zshenv; do [ -e "$HOME/.$f" ] || touch "$st/created-$f"; done
  # zsh writes completion caches; down removes them only if there were none.
  compgen -G "$HOME/.zcompdump*" >/dev/null || touch "$st/no-zcompdump"
  touch "$st/recorded"
fi

rpm -q zsh >/dev/null 2>&1 || fitout run -- sudo dnf install -y zsh
if [ ! -e "$HOME/.oh-my-zsh" ]; then
  fitout run -- git clone -q --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
fi
for f in zshenv zshrc; do
  rc="$HOME/.$f"
  grep -Fq '# >>> fitout zsh >>>' "$rc" 2>/dev/null && continue
  if [ -s "$rc" ] && [ -n "$(tail -c1 "$rc")" ]; then echo >> "$rc"; fi
  printf '# >>> fitout zsh >>>\nsource %q\n# <<< fitout zsh <<<\n' "$config/$f" >> "$rc"
  echo "Added a block to $rc"
done
zsh_path=$(command -v zsh)
if [ "$(getent passwd "$user" | cut -d: -f7)" != "$zsh_path" ]; then
  fitout run -- sudo usermod --shell "$zsh_path" "$user"
  fitout finish --logout "Log out and back in to make zsh your login shell."
fi
