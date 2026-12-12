#!/usr/bin/env bash
export LC_ALL=C PATH="$PATH:/usr/sbin:/sbin"
bad_cnt="$(find /var/log -type f -perm /0137 2>/dev/null | wc -l)"
if [ "$bad_cnt" -eq 0 ]; then
  echo "PASS|0 file vi pham quyen trong /var/log"
else
  echo "FAIL|co $bad_cnt file trong /var/log du quyen"
fi
