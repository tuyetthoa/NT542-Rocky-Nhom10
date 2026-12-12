#!/usr/bin/env bash
# CIS 5.4.1.1 - khac phuc han dung mat khau. Cach dung: ./fix.sh web|db [-y]
# Sao luu /etc/login.defs, dat PASS_MAX_DAYS 365, ghi ngay doi mat khau cho tai khoan bi trong,
# ap han 365 ngay cho moi tai khoan vi pham. Rui ro: medium, khong khoa may.

ID="5.4.1.1"
h="$1"
[ -z "$h" ] && { echo "Cach dung: $0 web|db [-y]"; exit 1; }
if [ "$2" != "-y" ]; then
  read -rp "Khac phuc $ID tren may $h (sua login.defs, chage cac tai khoan)? [y/N] " a
  [[ "$a" =~ ^[yY]$ ]] || { echo "Bo qua."; exit 0; }
fi

ssh -o BatchMode=yes "$h" 'bash -s' <<'EOF'
set -e
ts=$(date +%Y%m%d%H%M%S)
sudo cp -p /etc/login.defs "/etc/login.defs.bak.$ts"
echo "Da sao luu /etc/login.defs.bak.$ts"
if grep -Pq '^\h*PASS_MAX_DAYS\b' /etc/login.defs; then
  sudo sed -ri 's/^\s*PASS_MAX_DAYS\s+.*/PASS_MAX_DAYS\t365/' /etc/login.defs
else
  printf 'PASS_MAX_DAYS\t365\n' | sudo tee -a /etc/login.defs >/dev/null
fi
today=$(date +%Y-%m-%d)
sudo awk -F: '/^[^:]+:[^!*]/ && $3=="" {print $1}' /etc/shadow | while read -r u; do
  echo "Ghi ngay doi mat khau: $u"; sudo chage -d "$today" "$u"
done
sudo awk -F: '(/^[^:]+:[^!*]/ && ($5>365 || $5<1)) {print $1}' /etc/shadow | while read -r u; do
  echo "Dat han 365 ngay: $u"; sudo chage --maxdays 365 "$u"
done
echo "Xong 5.4.1.1"
EOF
