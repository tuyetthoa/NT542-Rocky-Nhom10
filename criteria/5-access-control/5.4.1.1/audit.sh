#!/usr/bin/env bash
# CIS Rocky Linux 10 - 5.4.1.1 Ensure password expiration is configured (Level 1, Automated)
# Nguoi phu trach: Dao Duc Thinh (nhom B)
# Chay tren may control, SSH sang may dich, chi doc. Moi may in mot dong KQ|ID|may|ket qua|ghi chu.
# PASS khi: PASS_MAX_DAYS trong /etc/login.defs tu 1 den 365, khong tai khoan co mat khau nao
#           co han ngoai 1-365 ngay, va khong tai khoan nao bi trong ngay doi mat khau (bo sung cua nhom).

ID="5.4.1.1"
source ${ROOT:-$HOME/cis}/lib/kq.sh
HOSTS="${HOSTS:-web db}"

REMOTE=$(cat <<'EOF'
v=$(grep -Pi -- '^\h*PASS_MAX_DAYS\h+\d+\b' /etc/login.defs | awk '{print $2}' | tail -1)
vp=$(sudo -n awk -F: '(/^[^:]+:[^!*]/ && ($5>365 || $5<1)) {printf "%s=%s ", $1, $5}' /etc/shadow) \
  || { echo "ERROR|khong doc duoc /etc/shadow (can sudo)"; exit 0; }
th=$(sudo -n awk -F: '/^[^:]+:[^!*]/ && $3=="" {printf "%s ", $1}' /etc/shadow)
if [[ "$v" =~ ^[0-9]+$ ]] && (( v >= 1 && v <= 365 )) && [ -z "$vp" ] && [ -z "$th" ]; then
  echo "PASS|PASS_MAX_DAYS=$v, khong tai khoan vi pham"
else
  note="login.defs PASS_MAX_DAYS=${v:-khong khai bao}"
  [ -n "$vp" ] && note="$note; vi pham: ${vp% }"
  [ -n "$th" ] && note="$note; thieu ngay doi mat khau: ${th% }"
  echo "FAIL|$note"
fi
EOF
)

for h in $HOSTS; do
  out=$(ssh -o BatchMode=yes -o ConnectTimeout=8 "$h" 'bash -s' <<<"$REMOTE" 2>/dev/null | tail -1)
  [ -z "$out" ] && { kq "$ID" "$h" ERROR "khong ket noi duoc may $h"; continue; }
  kq "$ID" "$h" "${out%%|*}" "${out#*|}"
done
