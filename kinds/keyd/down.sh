#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
copr=alternateved/keyd
conf=/etc/keyd/default.conf

systemctl is-enabled -q keyd 2>/dev/null && fitout run -- sudo systemctl disable --now keyd
systemctl is-active -q keyd 2>/dev/null && fitout run -- sudo systemctl stop keyd
sudo test -e "$conf" && fitout run -- sudo rm -f "$conf"
[ -f "$st/had-package" ] || ! rpm -q keyd >/dev/null 2>&1 || fitout run -- sudo dnf5 remove -y keyd
if [ -f "$st/created-dir" ] && sudo test -d /etc/keyd && [ -z "$(sudo ls -A /etc/keyd)" ]; then
  fitout run -- sudo rmdir /etc/keyd
fi
[ -f "$st/had-copr" ] || ! dnf5 copr list 2>/dev/null | grep -q "/$copr\b" || fitout run -- sudo dnf5 copr remove -y "$copr"
while read -r key; do
  [ -n "$key" ] && rpm -q "$key" >/dev/null 2>&1 && fitout run -- sudo rpm -e "$key"
done < "$st/added-keys"
while read -r u; do [ -n "$u" ] && getent passwd "$u" >/dev/null && fitout run -- sudo userdel "$u"; done < "$st/added-users"
while read -r g; do [ -n "$g" ] && getent group "$g" >/dev/null && fitout run -- sudo groupdel "$g"; done < "$st/added-groups"
true
