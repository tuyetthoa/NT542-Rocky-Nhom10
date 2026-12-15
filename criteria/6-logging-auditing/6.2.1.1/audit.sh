#!/usr/bin/env bash
export LC_ALL=C PATH="$PATH:/usr/sbin:/sbin"
en="$(systemctl is-enabled systemd-journald 2>/dev/null || true)"
ac="$(systemctl is-active systemd-journald 2>/dev/null || true)"
if [[ "$en" =~ ^(static|enabled)$ ]] && [ "$ac" = "active" ]; then
  echo "PASS|enabled=$en, active=$ac"
else
  echo "FAIL|enabled=${en:-unknown}, active=${ac:-unknown}"
fi
