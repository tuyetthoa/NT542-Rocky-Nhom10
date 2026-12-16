#!/usr/bin/env bash
DIR="$(cd "$(dirname "$0")" && pwd)"
# Dung: 7.1.5_run_remediate.sh web|db
source ${ROOT:-$HOME/cis}/config/hosts.conf
case "$1" in web) ip=$WEB;; db) ip=$DB;; *) echo "Dung: $0 web|db"; exit 2;; esac
read -r -p "Quan tri vien xac nhan khac phuc 7.1.5 tren $1? (go YES de dong y): " a
[ "$a" = "YES" ] || { echo "Da huy, khong thay doi may dich"; exit 3; }
ssh -o StrictHostKeyChecking=accept-new -i "$KEY" rocky@"$ip" "sudo bash -s" < $DIR/7.1.5_remediate.sh
