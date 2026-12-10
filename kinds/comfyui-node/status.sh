#!/bin/bash
# up when the node's repo is cloned.
. "$(dirname "$0")/lib.sh"
[ -d "$dest/.git" ] && echo up || echo down
