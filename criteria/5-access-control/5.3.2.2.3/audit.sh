#!/usr/bin/env bash
# CIS Rocky Linux 10 - 5.3.2.2.3 Ensure password complexity is configured (Level 1, MANUAL)
# Nguoi phu trach: Dao Duc Thinh (nhom B)
# Chay tren may control, SSH sang may dich, chi doc. Moi may in mot dong KQ|ID|may|ket qua|ghi chu.
# Tieu chi Manual: tai lieu khong dat nguong co dinh, muc "du" do chinh sach cong ty quyet dinh.
#   - PAM ghi de tham so yeu (minclass < 4 hoac credit >= 0)  -> FAIL
#   - chua dat tham so do phuc tap nao                          -> FAIL (chua cau hinh)
#   - da dat minclass hoac credit                               -> PASS co dieu kien (can doi chieu chinh sach)

ID="5.3.2.2.3"
source ${ROOT:-$HOME/cis}/lib/kq.sh
HOSTS="${HOSTS:-web db}"

REMOTE=$(cat <<'EOF'
CONFS="/etc/security/pwquality.conf /etc/security/pwquality.conf.d/*.conf"
cfg=$(grep -Phsi -- '^\h*(minclass|[dulo]credit)\b' $CONFS 2>/dev/null | tr -d ' ' | paste -sd, -)
bad=$(grep -Psi -- '^\h*password\h+(requisite|required|sufficient)\h+pam_pwquality\.so\h+([^#\n\r]+\h+)?(minclass=[0-3]|[dulo]credit=[^-]\d*)\b' /etc/pam.d/system-auth /etc/pam.d/password-auth 2>/dev/null)
if [ -n "$bad" ]; then
  echo "FAIL|Manual: PAM ghi de tham so do phuc tap yeu"
elif [ -z "$cfg" ]; then
  echo "FAIL|Manual: chua cau hinh do phuc tap (minclass, credit deu mac dinh 0)"
else
  echo "PASS_DK|Manual: $cfg, can doi chieu chinh sach mat khau cong ty"
fi
EOF
)

for h in $HOSTS; do
  out=$(ssh -o BatchMode=yes -o ConnectTimeout=8 "$h" 'bash -s' <<<"$REMOTE" 2>/dev/null | tail -1)
  [ -z "$out" ] && { kq "$ID" "$h" ERROR "khong ket noi duoc may $h"; continue; }
  kq "$ID" "$h" "${out%%|*}" "${out#*|}"
done
