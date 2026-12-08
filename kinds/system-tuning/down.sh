#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
conf=/etc/sysctl.d/60-inotify.conf
dropin_dir=/etc/systemd/system/user@.service.d
dropin=$dropin_dir/90-oomd-swap.conf

if [ ! -f "$st/had-conf" ] && sudo test -e "$conf"; then fitout run -- sudo rm -f "$conf"; fi
while read -r key value; do
  [ -n "$key" ] && fitout run -- sudo sysctl -q -w "$key=$value"
done < "$st/old-values"

if [ ! -f "$st/had-dropin" ] && sudo test -e "$dropin"; then fitout run -- sudo rm -f "$dropin"; fi
if [ -f "$st/created-dropin-dir" ] && sudo test -d "$dropin_dir" && [ -z "$(sudo ls -A "$dropin_dir")" ]; then
  fitout run -- sudo rmdir "$dropin_dir"
fi
fitout run -- sudo systemctl daemon-reload
