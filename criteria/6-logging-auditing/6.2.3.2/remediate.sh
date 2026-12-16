#!/usr/bin/env bash
set -e
export LC_ALL=C PATH="$PATH:/usr/sbin:/sbin"
rpm -q rsyslog >/dev/null 2>&1 || dnf install -y rsyslog >/dev/null
systemctl unmask rsyslog >/dev/null 2>&1 || true
systemctl enable --now rsyslog
echo "Da bat va khoi dong rsyslog"
