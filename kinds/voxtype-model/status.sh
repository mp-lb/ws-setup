#!/bin/bash
voxtype setup model --list 2>/dev/null | grep -qE "^\s+$FITOUT_PARAM_MODEL " && echo up || echo down
