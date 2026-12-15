#!/usr/bin/env bash
# CIS Rocky Linux 10 - 5.3.2.2.2 Ensure password length is configured (Level 1, Automated)
# Nguoi phu trach: Dao Duc Thinh (nhom B)
# Chay tren may control, SSH sang may dich, chi doc. Moi may in mot dong KQ|ID|may|ket qua|ghi chu.
# PASS khi: minlen >= 14 trong pwquality.conf hoac pwquality.conf.d/*.conf, va PAM khong ghi de minlen < 14.

ID="5.3.2.2.2"
source ${ROOT:-$HOME/cis}/lib/kq.sh
HOSTS="${HOSTS:-web db}"

REMOTE=$(cat <<'EOF'
CONFS="/etc/security/pwquality.conf /etc/security/pwquality.conf.d/*.conf"
ok=$(grep -Psi -- '^\h*minlen\h*=\h*(1[4-9]|[2-9][0-9]|[1-9][0-9]{2,})\b' $CONFS 2>/dev/null)
bad=$(grep -Psi -- '^\h*password\h+(requisite|required|sufficient)\h+pam_pwquality\.so\h+([^#\n\r]+\h+)?minlen\h*=\h*([0-9]|1[0-3])\b' /etc/pam.d/system-auth /etc/pam.d/password-auth 2>/dev/null)
cur=$(grep -Phsi -- '^\h*minlen\h*=\h*\d+' $CONFS 2>/dev/null | tr -d ' ' | tail -1)
if [ -n "$ok" ] && [ -z "$bad" ]; then
  echo "PASS|${cur:-minlen>=14}"
else
  note="${cur:-minlen chua dat, dung mac dinh 8}"
  [ -n "$bad" ] && note="$note; PAM ghi de minlen < 14"
  echo "FAIL|$note"
fi
EOF
)

for h in $HOSTS; do
  out=$(ssh -o BatchMode=yes -o ConnectTimeout=8 "$h" 'bash -s' <<<"$REMOTE" 2>/dev/null | tail -1)
  [ -z "$out" ] && { kq "$ID" "$h" ERROR "khong ket noi duoc may $h"; continue; }
  kq "$ID" "$h" "${out%%|*}" "${out#*|}"
done
