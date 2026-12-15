#!/usr/bin/env bash
# CIS Rocky Linux 10 - 2.1.18 Ensure web server services are not in use (Level 1, Automated)
# Nguoi phu trach: Dao Duc Thinh (nhom B)
# Chay tren may control, SSH sang may dich, chi doc. Moi may in mot dong KQ|ID|may|ket qua|ghi chu.
#   - httpd va nginx deu chua cai                                       -> PASS
#   - goi con nhung dich vu (va httpd.socket) khong enabled, khong active -> PASS co dieu kien
#   - dich vu web dang bat hoac dang chay                                -> FAIL
# May trong APPROVED_WEB (mac dinh: web) duoc phep chay web server theo kich ban cong ty ABC:
# van bao FAIL nhung ghi chu "chap nhan", va fix.sh se tu choi khac phuc tren may nay.

ID="2.1.18"
source ${ROOT:-$HOME/cis}/lib/kq.sh
HOSTS="${HOSTS:-web db}"
APPROVED_WEB="${APPROVED_WEB:-web}"

REMOTE=$(cat <<'EOF'
pk=$(rpm -q httpd nginx 2>/dev/null | grep -v 'not installed' | paste -sd, -)
if [ -z "$pk" ]; then echo "PASS|httpd, nginx khong duoc cai"; exit 0; fi
run=$(systemctl show httpd.socket httpd.service nginx.service -p Id,UnitFileState,ActiveState 2>/dev/null \
      | awk -F= '/^Id=/{u=$2} /^(UnitFileState|ActiveState)=(enabled|active)$/{print u":"$2}' | sort -u | paste -sd, -)
if [ -z "$run" ]; then
  echo "PASS_DK|da cai $pk nhung dich vu khong bat, khong chay"
else
  echo "FAIL|$run"
fi
EOF
)

for h in $HOSTS; do
  out=$(ssh -o BatchMode=yes -o ConnectTimeout=8 "$h" 'bash -s' <<<"$REMOTE" 2>/dev/null | tail -1)
  [ -z "$out" ] && { kq "$ID" "$h" ERROR "khong ket noi duoc may $h"; continue; }
  res="${out%%|*}"; note="${out#*|}"
  if [ "$res" = "FAIL" ] && [[ " $APPROVED_WEB " == *" $h "* ]]; then
    note="$note; chap nhan: web server la chuc nang chinh cua may, khong khac phuc"
  fi
  kq "$ID" "$h" "$res" "$note"
done
