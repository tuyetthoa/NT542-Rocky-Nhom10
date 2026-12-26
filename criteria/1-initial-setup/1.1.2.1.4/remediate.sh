#!/usr/bin/env bash
# CIS 1.1.2.1.4 - Remediation
findmnt -kn /tmp >/dev/null 2>&1 || { echo "Bo qua: /tmp khong phai phan vung rieng"; exit 0; }
cp -p /etc/fstab /etc/fstab.bak-cis-1.1.2.1.4-$(date +%Y%m%d%H%M%S)
sed -ri '/^[^#]\S*\s+\/tmp\s/{/noexec/!s/^(\S+\s+\/tmp\s+\S+\s+)(\S+)/\1\2,noexec/}' /etc/fstab
systemctl daemon-reload
mount -o remount /tmp
