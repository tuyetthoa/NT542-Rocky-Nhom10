#!/usr/bin/env bash
export LC_ALL=C PATH="$PATH:/usr/sbin:/sbin"
if ! rpm -q rsyslog >/dev/null 2>&1; then
  echo "FAIL|chua cai goi rsyslog"; exit 0
fi
en="$(systemctl is-enabled rsyslog 2>/dev/null || true)"
ac="$(systemctl is-active rsyslog 2>/dev/null || true)"
if [ "$en" = "enabled" ] && [ "$ac" = "active" ]; then
  echo "PASS|enabled=$en, active=$ac"
else
  echo "FAIL|enabled=${en:-unknown}, active=${ac:-unknown}"
fi
