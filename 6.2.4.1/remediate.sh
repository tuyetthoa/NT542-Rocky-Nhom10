#!/usr/bin/env bash
set -e
export LC_ALL=C PATH="$PATH:/usr/sbin:/sbin"
find /var/log -type f -perm /0137 -exec chmod u-x,g-wx,o-rwx {} +
echo "Da chuan hoa quyen truy cap cac file trong /var/log"
