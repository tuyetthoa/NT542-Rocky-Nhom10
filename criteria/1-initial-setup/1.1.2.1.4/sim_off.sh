#!/usr/bin/env bash
# Don ca mo phong, tra may web ve hien trang
[ -e /etc/fstab.bak-sim ] || { echo "DUNG: khong co /etc/fstab.bak-sim"; exit 1; }
systemctl stop php-fpm
if umount /tmp; then
  cp -a /etc/fstab.bak-sim /etc/fstab
  rm -f /etc/fstab.bak-sim /etc/fstab.bak-cis-1.1.2.1.4-*
  systemctl daemon-reload
else
  echo "LOI: umount /tmp that bai, chua khoi phuc fstab"
fi
systemctl start php-fpm
findmnt -kn /tmp; echo "findmnt_exit=$?"
grep -w /tmp /etc/fstab; echo "fstab_exit=$?"
