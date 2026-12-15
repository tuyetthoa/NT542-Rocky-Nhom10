#!/usr/bin/env bash
set -e
export LC_ALL=C PATH="$PATH:/usr/sbin:/sbin"
systemctl unmask systemd-journald.service systemd-journald.socket >/dev/null 2>&1 || true
systemctl start systemd-journald.socket systemd-journald.service
echo "Da khoi dong lai systemd-journald"
