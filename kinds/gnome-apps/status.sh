#!/bin/bash
# up once it has run (its record holds what it removed).
[ -f "$FITOUT_STATE/removed-packages" ] && echo up || echo down
