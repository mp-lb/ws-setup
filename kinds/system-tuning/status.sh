#!/bin/bash
. "$(dirname "$0")/files.sh"
for entry in "${files[@]}"; do test -e "${entry%%|*}" || { echo down; exit 0; }; done
echo up
