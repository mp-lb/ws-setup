#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
# Never removed, whatever the allowlist says.
mandatory=(gnome-control-center gnome-software nautilus ptyxis)
# If dnf would remove any of these as a side effect, stop.
protected=("${mandatory[@]}" gnome-shell gnome-session gdm mutter
           NetworkManager dnf5 rpm systemd kernel kernel-core sudo)

mapfile -t keep < <(grep -vE '^\s*(#|$)' "$FITOUT_MANIFEST_DIR/$FITOUT_PARAM_ALLOWLIST" | awk '{print $1}')
keep+=("${mandatory[@]}")
on() { local x=$1; shift; printf '%s\n' "$@" | grep -qx "$x"; }

remove=()
for f in /usr/share/applications/*.desktop; do
  grep -qiE '^NoDisplay=true' "$f" && continue
  if grep -qiE '^OnlyShowIn=' "$f" && ! grep -qiE '^OnlyShowIn=.*GNOME' "$f"; then continue; fi
  pkg=$(rpm -qf --qf '%{NAME}' "$f" 2>/dev/null) || continue
  [ "$(rpm -q --qf '%{VENDOR}' "$pkg")" = "Fedora Project" ] || continue
  on "$pkg" "${keep[@]}" && continue
  [ ${#remove[@]} -gt 0 ] && on "$pkg" "${remove[@]}" && continue
  remove+=("$pkg")
done

restore=()
touch "$st/removed-packages"
while read -r pkg; do
  [ -n "$pkg" ] || continue
  rpm -q "$pkg" >/dev/null 2>&1 && continue
  on "$pkg" "${keep[@]}" && restore+=("$pkg")
done < "$st/removed-packages"

if [ ${#remove[@]} -eq 0 ] && [ ${#restore[@]} -eq 0 ]; then
  echo "App grid already matches the allowlist."
  exit 0
fi

if [ ${#remove[@]} -gt 0 ]; then
  echo "Removing: ${remove[*]}"
  preview=$(sudo dnf remove --assumeno "${remove[@]}" 2>&1 || true)
  for p in "${protected[@]}"; do
    if echo "$preview" | awk '/^ +[^ ]/ {print $1}' | grep -qx "$p"; then
      echo "$preview" >&2
      echo "Stopping: this would also remove $p, which is protected. Nothing changed." >&2
      exit 1
    fi
  done
fi
[ ${#restore[@]} -eq 0 ] || echo "Bringing back: ${restore[*]}"

names_before=$(rpm -qa --qf '%{NAME}\n' | sort -u)
[ ${#restore[@]} -eq 0 ] || fitout run -- sudo dnf install -y "${restore[@]}"
[ ${#remove[@]} -eq 0 ] || fitout run -- sudo dnf remove -y "${remove[@]}"

# Everything removed so far (apps and the dependencies that went with them),
# minus anything installed again.
{
  cat "$st/removed-packages"
  comm -23 <(echo "$names_before") <(rpm -qa --qf '%{NAME}\n' | sort -u)
} | sort -u | while read -r pkg; do
  rpm -q "$pkg" >/dev/null 2>&1 || echo "$pkg"
done > "$st/removed-packages.new"
mv "$st/removed-packages.new" "$st/removed-packages"
echo "Removed so far: $(wc -l < "$st/removed-packages") package(s)."
