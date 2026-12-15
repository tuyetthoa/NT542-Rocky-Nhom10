#!/usr/bin/env bash
# CIS Rocky Linux 10 - 5.3.2.1.1 Ensure password failed attempts lockout is configured (Level 1, Automated)
# Nguoi phu trach: Dao Duc Thinh (nhom B)
# Chay tren may control, SSH sang may dich, chi doc. Moi may in mot dong KQ|ID|may|ket qua|ghi chu.
# PASS khi: deny tu 1 den 5 trong /etc/security/faillock.conf, PAM khong ghi de deny sai,
#           va pam_faillock thuc su duoc nap trong system-auth, password-auth (bo sung cua nhom).

ID="5.3.2.1.1"
source ${ROOT:-$HOME/cis}/lib/kq.sh
HOSTS="${HOSTS:-web db}"

REMOTE=$(cat <<'EOF'
PAMS="/etc/pam.d/system-auth /etc/pam.d/password-auth"
deny=$(grep -Pi -- '^\h*deny\h*=\h*[1-5]\b' /etc/security/faillock.conf 2>/dev/null | tr -d ' ' | tail -1)
bad=$(grep -Pi -- '^\h*auth\h+(requisite|required|sufficient)\h+pam_faillock\.so\h+([^#\n\r]+\h+)?deny\h*=\h*(0|[6-9]|[1-9][0-9]+)\b' $PAMS 2>/dev/null)
nap=1
for f in $PAMS; do grep -q pam_faillock "$f" 2>/dev/null || nap=0; done
if [ -n "$deny" ] && [ -z "$bad" ] && [ "$nap" = 1 ]; then
  echo "PASS|$deny, pam_faillock da nap"
else
  note=""
  [ -z "$deny" ] && note="khong khai bao deny 1-5 trong faillock.conf"
  [ -n "$bad" ] && note="${note:+$note; }PAM ghi de deny sai"
  [ "$nap" = 0 ] && note="${note:+$note; }pam_faillock chua duoc nap"
  echo "FAIL|$note"
fi
EOF
)

for h in $HOSTS; do
  out=$(ssh -o BatchMode=yes -o ConnectTimeout=8 "$h" 'bash -s' <<<"$REMOTE" 2>/dev/null | tail -1)
  [ -z "$out" ] && { kq "$ID" "$h" ERROR "khong ket noi duoc may $h"; continue; }
  kq "$ID" "$h" "${out%%|*}" "${out#*|}"
done
