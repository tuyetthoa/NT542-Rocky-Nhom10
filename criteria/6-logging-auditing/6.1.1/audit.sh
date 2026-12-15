#!/usr/bin/env bash
export LC_ALL=C PATH="$PATH:/usr/sbin:/sbin"
if ! rpm -q aide >/dev/null 2>&1; then
  echo "FAIL|chua cai goi aide"
elif [ ! -f /var/lib/aide/aide.db.gz ]; then
  echo "FAIL|da cai aide nhung thieu file aide.db.gz"
else
  ver="$(rpm -q aide)"
  echo "PASS|$ver + aide.db.gz san sang"
fi
