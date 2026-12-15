#!/usr/bin/env bash
export LC_ALL=C PATH="$PATH:/usr/sbin:/sbin"
if grep -Eqs '^\s*[^#].*@@?' /etc/rsyslog.conf /etc/rsyslog.d/*.conf; then
  echo "PASS|da cau hinh gui log ve remote host"
else
  echo "FAIL|chua cau hinh remote log host (Manual)"
fi
