#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
pkgs=(moby-engine docker-compose docker-buildx)
user=$(id -un)

# Record first, once.
if [ ! -f "$st/recorded" ]; then
  rpm -qa --qf '%{NAME}\n' | sort -u > "$st/rpm-before"
  getent group docker >/dev/null || touch "$st/created-group"
  id -nG "$user" | tr ' ' '\n' | grep -qx docker || touch "$st/added-to-group"
  systemctl is-enabled docker.service 2>/dev/null > "$st/service-was" || echo absent > "$st/service-was"
  for d in /var/lib/docker /var/lib/containerd /etc/docker /etc/cni "$HOME/.docker"; do
    sudo test -e "$d" || echo "$d"
  done > "$st/absent-dirs"
  touch "$st/recorded"
fi

fitout run -- sudo dnf install -y "${pkgs[@]}"
# Everything the install added, dependencies included (runc stays otherwise,
# because podman can use it too).
comm -13 "$st/rpm-before" <(rpm -qa --qf '%{NAME}\n' | sort -u) > "$st/added-packages"
getent group docker >/dev/null || fitout run -- sudo groupadd docker
if ! id -nG "$user" | tr ' ' '\n' | grep -qx docker && ! getent group docker | cut -d: -f4 | tr ',' '\n' | grep -qx "$user"; then
  fitout run -- sudo usermod -aG docker "$user"
fi
fitout run -- sudo systemctl enable --now docker.service
if ! id -nG | tr ' ' '\n' | grep -qx docker; then
  fitout finish --logout "Log out and back in so docker works without sudo."
fi
