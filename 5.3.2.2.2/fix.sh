#!/usr/bin/env bash
# CIS 5.3.2.2.2 - dat do dai mat khau toi thieu 14. Cach dung: ./fix.sh web|db [-y]
# Vo hieu dong minlen trong pwquality.conf, dat minlen = 14 trong pwquality.conf.d/50-pwlength.conf.
# Rui ro: low, chi ap cho mat khau dat moi. Hoan tac: xoa tep 50-pwlength.conf.

ID="5.3.2.2.2"
h="$1"
[ -z "$h" ] && { echo "Cach dung: $0 web|db [-y]"; exit 1; }
if [ "$2" != "-y" ]; then
  read -rp "Khac phuc $ID tren may $h (minlen = 14)? [y/N] " a
  [[ "$a" =~ ^[yY]$ ]] || { echo "Bo qua."; exit 0; }
fi

ssh -o BatchMode=yes "$h" 'bash -s' <<'EOF'
set -e
ts=$(date +%Y%m%d%H%M%S)
sudo cp -p /etc/security/pwquality.conf "/etc/security/pwquality.conf.bak.$ts"
echo "Da sao luu /etc/security/pwquality.conf.bak.$ts"
sudo sed -ri 's/^\s*minlen\s*=/# &/' /etc/security/pwquality.conf
sudo mkdir -p /etc/security/pwquality.conf.d
printf '%s\n' "minlen = 14" | sudo tee /etc/security/pwquality.conf.d/50-pwlength.conf >/dev/null
echo "Xong 5.3.2.2.2 (/etc/security/pwquality.conf.d/50-pwlength.conf: minlen = 14)"
EOF
