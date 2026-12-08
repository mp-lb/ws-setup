#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
conf=/etc/sysctl.d/60-inotify.conf
dropin_dir=/etc/systemd/system/user@.service.d
dropin=$dropin_dir/90-oomd-swap.conf

if [ ! -f "$st/recorded" ]; then
  for k in fs.inotify.max_user_watches fs.inotify.max_user_instances; do
    echo "$k $(sysctl -n $k)"
  done > "$st/old-values"
  sudo test -e "$conf" && touch "$st/had-conf"
  sudo test -d "$dropin_dir" || touch "$st/created-dropin-dir"
  sudo test -e "$dropin" && touch "$st/had-dropin"
  touch "$st/recorded"
fi
if [ -f "$st/had-conf" ] || [ -f "$st/had-dropin" ]; then
  echo "$conf or $dropin already exists; not overwriting it" >&2; exit 1
fi

printf 'fs.inotify.max_user_watches = 524288\nfs.inotify.max_user_instances = 1024\n' > "$st/inotify.conf"
fitout run -- sudo install -m 644 "$st/inotify.conf" "$conf"
fitout run -- sudo sysctl -q --load "$conf"

printf '[Service]\nManagedOOMSwap=kill\n' > "$st/oomd.conf"
fitout run -- sudo mkdir -p "$dropin_dir"
fitout run -- sudo install -m 644 "$st/oomd.conf" "$dropin"
fitout run -- sudo systemctl daemon-reload
fitout finish --logout "Log out and back in for the memory watchdog to cover your session."
