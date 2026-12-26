#!/usr/bin/env bash
# CIS 1.1.2.1.4 
if findmnt -kn /tmp >/dev/null 2>&1; then
  echo "TMP_MOUNT=yes"
  findmnt -kn /tmp | grep -v noexec
else
  echo "TMP_MOUNT=no"
fi
