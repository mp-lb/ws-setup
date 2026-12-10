#!/bin/bash
set -euo pipefail
st=$FITOUT_STATE
. "$(dirname "$0")/files.sh"

if [ ! -f "$st/recorded" ]; then
  for k in fs.inotify.max_user_watches fs.inotify.max_user_instances; do
    echo "$k $(sysctl -n $k)"
  done > "$st/old-values"
  : > "$st/created-dirs"
  for entry in "${files[@]}"; do
    path=${entry%%|*}
    if sudo test -e "$path"; then echo "$path already exists; not overwriting it" >&2; exit 1; fi
    dir=$(dirname "$path")
    sudo test -d "$dir" || echo "$dir" >> "$st/created-dirs"
  done
  touch "$st/recorded"
fi

for entry in "${files[@]}"; do
  path=${entry%%|*}
  printf "${entry#*|}" > "$st/file"
  fitout run -- sudo install -D -m 644 "$st/file" "$path"
done
rm -f "$st/file"

fitout run -- sudo sysctl -q --load /etc/sysctl.d/60-inotify.conf
fitout run -- sudo systemctl daemon-reload
# oomd only learns about rules when units register with it, so restart it and
# have the session re-register its slices.
fitout run -- sudo systemctl restart systemd-oomd
fitout run -- systemctl --user daemon-reload
