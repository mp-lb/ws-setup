#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
user=$(id -un)

# Keep images, containers and volumes if there are any.
keep_data=no
if sudo docker info >/dev/null 2>&1; then
  if [ -n "$(sudo docker ps -aq)$(sudo docker images -q)$(sudo docker volume ls -q)" ]; then keep_data=yes; fi
fi

case "$(cat "$st/service-was" 2>/dev/null)" in
  enabled) ;;
  *) fitout run -- sudo systemctl disable --now docker.service docker.socket || true ;;
esac
if [ -f "$st/added-to-group" ] && getent group docker | cut -d: -f4 | tr ',' '\n' | grep -qx "$user"; then
  fitout run -- sudo gpasswd -d "$user" docker
fi
mapfile -t remove < <(while read -r p; do [ -n "$p" ] && rpm -q "$p" >/dev/null 2>&1 && echo "$p"; done < "$st/added-packages")
if [ ${#remove[@]} -gt 0 ]; then fitout run -- sudo dnf remove -y "${remove[@]}"; fi
if [ -f "$st/created-group" ] && getent group docker >/dev/null; then fitout run -- sudo groupdel docker; fi

while read -r d; do
  [ -n "$d" ] || continue
  if [ "$keep_data" = yes ] && [[ $d == /var/lib/* ]]; then
    fitout finish "Docker's images and volumes were kept in $d; sudo rm -rf $d to remove them."
    continue
  fi
  if sudo test -e "$d"; then fitout run -- sudo rm -rf -- "$d"; fi
done < "$st/absent-dirs"
if [ -f "$st/added-to-group" ]; then fitout finish --logout "Log out and back in to leave the docker group."; fi
