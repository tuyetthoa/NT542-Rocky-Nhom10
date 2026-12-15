#!/usr/bin/env bash
# CIS 7.1.5 - chi doc, chay tren may dich qua stdin
f=/etc/shadow
[ -e "$f" ] || { echo "7.1.5|$(hostname)|FAIL|khong tim thay $f"; exit 2; }
read -r mode owner group <<< "$(stat -Lc '%a %U %G' "$f")"
if [ "$mode" = "0" ] && [ "$owner" = "root" ] && [ "$group" = "root" ]; then
  echo "7.1.5|$(hostname)|PASS|mode=$mode owner=$owner group=$group"; exit 0
fi
echo "7.1.5|$(hostname)|FAIL|mode=$mode owner=$owner group=$group (ky vong mode=0 root:root)"; exit 1
