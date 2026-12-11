#!/usr/bin/env bash
# CIS 1.1.2.1.4 - noexec tren /tmp. CHI DOC. Ma thoat: 0=PASS 1=FAIL 2=N/A
host="$(hostname)"
if ! findmnt -kn /tmp >/dev/null 2>&1; then
  src="$(findmnt -nT /tmp -o TARGET,SOURCE,FSTYPE | tr -s ' ')"
  nx="khong"; findmnt -nT /tmp -o OPTIONS | grep -qw noexec && nx="co"
  echo "HOST=$host RESULT=NA DETAIL=\"/tmp khong phai mount rieng; nam tren: $src; noexec=$nx\""
  exit 2
fi
if findmnt -kn -o OPTIONS /tmp | grep -qw noexec; then
  echo "HOST=$host RESULT=PASS DETAIL=\"/tmp la mount rieng va co noexec\""; exit 0
fi
echo "HOST=$host RESULT=FAIL DETAIL=\"/tmp la mount rieng nhung khong co noexec\""
exit 1
