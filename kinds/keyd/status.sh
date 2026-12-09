#!/bin/bash
rpm -q keyd >/dev/null 2>&1 && test -e /etc/keyd/default.conf && systemctl is-active -q keyd && echo up || echo down
