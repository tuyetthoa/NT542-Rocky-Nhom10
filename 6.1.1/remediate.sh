#!/usr/bin/env bash
set -e
export LC_ALL=C PATH="$PATH:/usr/sbin:/sbin"
rpm -q aide >/dev/null 2>&1 || dnf install -y aide >/dev/null
if [ ! -f /var/lib/aide/aide.db.gz ]; then
  aide --init >/dev/null
  mv /var/lib/aide/aide.db.new.gz /var/lib/aide/aide.db.gz
fi
echo "Da cai dat AIDE va khoi tao database thanh cong"
