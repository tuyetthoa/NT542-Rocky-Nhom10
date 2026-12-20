#!/usr/bin/env bash
# CIS 7.1.5 - Ensure access to /etc/shadow is configured 
out=$(stat -Lc 'Access: (%#a/%A)  Uid: ( %u/ %U) Gid: ( %g/ %G)' /etc/shadow 2>/dev/null)
exp='Access: (0/----------)  Uid: ( 0/ root) Gid: ( 0/ root)'
if [ "$out" = "$exp" ]; then
  echo "7.1.5|$(hostname)|PASS|$out"; exit 0
fi
echo "7.1.5|$(hostname)|FAIL|${out:-khong doc duoc /etc/shadow}"; exit 1