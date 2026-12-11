#!/usr/bin/env bash
# CA MO PHONG: tao /tmp tmpfs CHUA co noexec (chay tren web qua stdin)
findmnt -kn /tmp >/dev/null && { echo "DUNG: /tmp dang la mount rieng"; exit 1; }
[ -e /etc/fstab.bak-sim ] && { echo "DUNG: da co /etc/fstab.bak-sim"; exit 1; }
cp -a /etc/fstab /etc/fstab.bak-sim || exit 1
echo 'tmpfs /tmp tmpfs defaults,rw,nosuid,nodev,size=1G,relatime 0 0' >> /etc/fstab
systemctl daemon-reload
mount /tmp && systemctl restart php-fpm
findmnt -kn /tmp
