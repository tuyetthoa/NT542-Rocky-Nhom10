#!/usr/bin/env bash
# CIS 5.3.2.1.1 - bat khoa tai khoan khi nhap sai mat khau. Cach dung: ./fix.sh web|db [-y]
# Bat tinh nang with-faillock cua authselect va dat deny = 5.
# Rui ro: CAO - sua PAM sai co the khoa dang nhap. Luon giu san mot phien SSH du phong.
# Mo khoa mot tai khoan: sudo faillock --user <ten> --reset

ID="5.3.2.1.1"
h="$1"
[ -z "$h" ] && { echo "Cach dung: $0 web|db [-y]"; exit 1; }
echo "CANH BAO: thao tac sua PAM. Giu san mot phien SSH vao may $h de du phong."
if [ "$2" != "-y" ]; then
  read -rp "Khac phuc $ID tren may $h (bat with-faillock, deny = 5)? [y/N] " a
  [[ "$a" =~ ^[yY]$ ]] || { echo "Bo qua."; exit 0; }
fi

ssh -o BatchMode=yes "$h" 'bash -s' <<'EOF'
set -e
prof=$(sudo authselect current 2>/dev/null | awk -F': ' '/Profile ID/ {print $2}')
if [ -z "$prof" ]; then echo "Khong co profile authselect, dung lai de sua thu cong."; exit 1; fi
case "$prof" in custom/*) echo "Profile custom ($prof): sua theo script Remediation cua CIS."; exit 1;; esac
ts=$(date +%Y%m%d%H%M%S)
sudo cp -p /etc/security/faillock.conf "/etc/security/faillock.conf.bak.$ts"
echo "Da sao luu /etc/security/faillock.conf.bak.$ts"
sudo authselect enable-feature with-faillock
if grep -Pq '^\h*deny\h*=' /etc/security/faillock.conf; then
  sudo sed -ri 's/^\s*deny\s*=.*/deny = 5/' /etc/security/faillock.conf
else
  echo 'deny = 5' | sudo tee -a /etc/security/faillock.conf >/dev/null
fi
echo "Xong 5.3.2.1.1 (profile $prof + with-faillock, deny = 5)"
EOF
