#!/bin/bash
test -e /etc/sysctl.d/60-inotify.conf && test -e /etc/systemd/system/user@.service.d/90-oomd-swap.conf && echo up || echo down
