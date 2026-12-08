#!/bin/bash
# Removes every Fedora app in the GNOME app grid that isn't on
# artifacts/gnome-apps/allowlist.txt,
# and reinstalls any removed app that has since been added to the allowlist.
#   1. Plan: lists apps to remove and to bring back, previews dnf's full
#      transaction, and stops if it would touch a protected package.
#   2. Confirms once.
#   3. Records, then runs dnf.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
state_root="${XDG_STATE_HOME:-$HOME/.local/state}/ws-setup/layers"
state="$state_root/gnome-apps"
source "$here/../../lib/plan.sh"
require_terminal

# Never removed, whatever the allowlist says.
mandatory=(gnome-control-center gnome-software nautilus ptyxis)
# If dnf's preview would remove any of these as a side effect, stop.
protected=("${mandatory[@]}" gnome-shell gnome-session gdm mutter
           NetworkManager dnf5 rpm systemd kernel kernel-core sudo)

mapfile -t keep < <(grep -vE '^\s*(#|$)' "$here/../../artifacts/gnome-apps/allowlist.txt" | awk '{print $1}')
keep+=("${mandatory[@]}")

# Packages other ws-setup layers installed are never candidates.
others=$(cat "$state_root"/*/added-packages 2>/dev/null || true)

# 1. Plan.
remove=()
for f in /usr/share/applications/*.desktop; do
  grep -qiE '^NoDisplay=true' "$f" && continue
  if grep -qiE '^OnlyShowIn=' "$f" && ! grep -qiE '^OnlyShowIn=.*GNOME' "$f"; then continue; fi
  pkg=$(rpm -qf --qf '%{NAME}' "$f" 2>/dev/null) || continue
  [ "$(rpm -q --qf '%{VENDOR}' "$pkg")" = "Fedora Project" ] || continue
  printf '%s\n' "${keep[@]}" | grep -qx "$pkg" && continue
  printf '%s\n' "$others" | grep -qx "$pkg" && continue
  printf '%s\n' "${remove[@]}" | grep -qx "$pkg" && continue
  remove+=("$pkg")
  printf '  remove  %-34s %s\n' "$(grep -m1 '^Name=' "$f" | cut -d= -f2-)" "$pkg"
done

# Removed earlier, now on the allowlist: bring back.
restore=()
if [ -f "$state/removed-packages" ]; then
  while read -r pkg; do
    rpm -q "$pkg" >/dev/null 2>&1 && continue
    if printf '%s\n' "${keep[@]}" | grep -qx "$pkg"; then
      restore+=("$pkg")
      echo "  restore $pkg (now on the allowlist)"
    fi
  done < "$state/removed-packages"
fi

if [ ${#remove[@]} -eq 0 ] && [ ${#restore[@]} -eq 0 ]; then
  echo "App grid already matches the allowlist."
  exit 0
fi

sudo -v
if [ ${#remove[@]} -gt 0 ]; then
  echo
  echo "dnf's full transaction, including dependencies removed with them:"
  preview=$(sudo dnf remove --assumeno "${remove[@]}" 2>&1 || true)
  echo "$preview"
  # Package names are the first word of the indented table rows.
  for p in "${protected[@]}"; do
    if echo "$preview" | awk '/^ +[^ ]/ {print $1}' | grep -qx "$p"; then
      echo "Stopping: this would also remove $p, which is protected." >&2
      exit 1
    fi
  done
fi

# 2. Confirm once.
read -r -p "Remove ${#remove[@]} app(s) and restore ${#restore[@]}? [y/N] " reply
[[ "$reply" == [Yy]* ]] || { echo "Cancelled. Nothing changed."; exit 0; }

# 3. Record, then run.
mkdir -p "$state"
touch "$state/removed-packages"
names_before=$(rpm -qa --qf '%{NAME}\n' | sort -u)

if [ ${#restore[@]} -gt 0 ]; then sudo dnf install -y "${restore[@]}"; fi
if [ ${#remove[@]} -gt 0 ]; then sudo dnf remove -y "${remove[@]}"; fi

# Everything this layer has removed (apps and the dependencies that went with
# them), minus anything installed again.
{
  cat "$state/removed-packages"
  comm -23 <(echo "$names_before") <(rpm -qa --qf '%{NAME}\n' | sort -u)
} | sort -u | while read -r pkg; do
  rpm -q "$pkg" >/dev/null 2>&1 || echo "$pkg"
done > "$state/removed-packages.new"
mv "$state/removed-packages.new" "$state/removed-packages"

echo "Removed so far by this layer: $(wc -l < "$state/removed-packages") package(s)."
echo "Undo with: bash $here/down.sh"
