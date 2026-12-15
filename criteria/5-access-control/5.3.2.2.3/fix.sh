#!/usr/bin/env bash
# CIS 5.3.2.2.3 (Manual) - dat do phuc tap mat khau theo chinh sach de xuat minclass = 4.
# Cach dung: ./fix.sh web|db [-y]
# Rui ro: low, chi ap cho mat khau dat moi. Hoan tac: xoa tep 50-pwcomplexity.conf.

ID="5.3.2.2.3"
h="$1"
[ -z "$h" ] && { echo "Cach dung: $0 web|db [-y]"; exit 1; }
if [ "$2" != "-y" ]; then
  read -rp "Khac phuc $ID tren may $h (minclass = 4)? [y/N] " a
  [[ "$a" =~ ^[yY]$ ]] || { echo "Bo qua."; exit 0; }
fi

ssh -o BatchMode=yes "$h" 'bash -s' <<'EOF'
set -e
ts=$(date +%Y%m%d%H%M%S)
sudo cp -p /etc/security/pwquality.conf "/etc/security/pwquality.conf.bak.$ts"
echo "Da sao luu /etc/security/pwquality.conf.bak.$ts"
sudo sed -ri 's/^\s*minclass\s*=/# &/' /etc/security/pwquality.conf
sudo mkdir -p /etc/security/pwquality.conf.d
printf '%s\n' "minclass = 4" | sudo tee /etc/security/pwquality.conf.d/50-pwcomplexity.conf >/dev/null
echo "Xong 5.3.2.2.3 (/etc/security/pwquality.conf.d/50-pwcomplexity.conf: minclass = 4)"
EOF
