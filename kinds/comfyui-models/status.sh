#!/bin/bash
# up when a copy finished and every file it copied is still there. (The source
# may be on a drive that isn't plugged in, so it isn't checked.)
st=$FITOUT_STATE
[ -f "$st/done" ] || { echo down; exit; }
while IFS= read -r f; do [ -e "$f" ] || { echo down; exit; }; done < "$st/copied"
echo up
