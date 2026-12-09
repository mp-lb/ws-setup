#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
copr=alternateved/keyd
conf=/etc/keyd/default.conf
src=$FITOUT_MANIFEST_DIR/$FITOUT_PARAM_CONFIG
[ -f "$src" ] || { echo "no keyd config at $src" >&2; exit 1; }

if [ ! -f "$st/recorded" ]; then
  dnf5 copr list 2>/dev/null | grep -q "/$copr\b" && touch "$st/had-copr"
  rpm -q keyd >/dev/null 2>&1 && touch "$st/had-package"
  sudo test -e "$conf" && { echo "$conf already exists; not overwriting it" >&2; exit 1; }
  sudo test -d /etc/keyd || touch "$st/created-dir"
  rpm -q gpg-pubkey --qf '%{NAME}-%{VERSION}-%{RELEASE}\n' 2>/dev/null | sort > "$st/keys-before" || true
  getent group | cut -d: -f1 | sort > "$st/groups-before"
  getent passwd | cut -d: -f1 | sort > "$st/users-before"
  touch "$st/recorded"
fi

[ -f "$st/had-copr" ] || fitout run -- sudo dnf5 copr enable -y "$copr"
fitout run -- sudo dnf5 install -y keyd
comm -13 "$st/keys-before" <(rpm -q gpg-pubkey --qf '%{NAME}-%{VERSION}-%{RELEASE}\n' 2>/dev/null | sort) > "$st/added-keys" || true
comm -13 "$st/groups-before" <(getent group | cut -d: -f1 | sort) > "$st/added-groups"
comm -13 "$st/users-before" <(getent passwd | cut -d: -f1 | sort) > "$st/added-users"

fitout run -- sudo mkdir -p /etc/keyd
fitout run -- sudo install -m 644 "$src" "$conf"
if systemctl is-active -q keyd; then
  fitout run -- sudo keyd reload
else
  fitout run -- sudo systemctl enable --now keyd
fi
