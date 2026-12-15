#!/usr/bin/env bash
source ${ROOT:-$HOME/cis}/lib/kq.sh
# CIS 3.3.1.18 - net.ipv4.tcp_syncookies (Level 1) - chay tu may control
# Dung: bash cis_3.3.1.18.sh audit       (chi doc, khong thay doi may dich)
#       bash cis_3.3.1.18.sh remediate   (can admin xac nhan truoc khi sua)
set -u
DIR="$(cd "$(dirname "$0")" && pwd)"
source "$DIR/${ROOT:-$HOME/cis}/config/env.sh"                      # WEB, DB, KEY
MODE="${1:-audit}"
HOSTS=("web:$WEB" "db:$DB")
AUDIT="$DIR/audit_3.3.1.18.sh"
FIX1="$DIR/remediate_3.3.1.18_fix.sh"
CONF="/etc/sysctl.d/60-ipv4_sysctl.conf"
REPORT="$DIR/report_3.3.1.18_$(date +%Y%m%d_%H%M%S).txt"
OPTS=(-i "$KEY" -o BatchMode=yes -o ConnectTimeout=8 -o StrictHostKeyChecking=accept-new)

rcmd() { local h="$1"; shift; ssh -n "${OPTS[@]}" "rocky@$h" "$@"; }
rssh() { local h="$1"; shift; ssh "${OPTS[@]}" "rocky@$h" "$@"; }

ROWS=(); FAILS=(); RC=0

audit_host() {
  local name="$1" ip="$2" run out val file st act
  if ! run=$(rcmd "$ip" "sysctl -n net.ipv4.tcp_syncookies" 2>/dev/null); then
    ROWS+=("$name|$ip|-|-|-|LOI KET NOI|Kiem tra ket noi SSH"); return 2
  fi
  out=$(rssh "$ip" "sudo bash -s" < "$AUDIT" 2>/dev/null)
  val=$(grep -o 'tcp_syncookies = [0-9]*' <<<"$out" | head -1 | awk '{print $3}')
  file=$(grep -o '"/[^"]*"' <<<"$out" | head -1 | tr -d '"')
  if   [ "$run" != "1" ]; then st="FAIL"; act="Xu ly ngay (gia tri dang chay khac 1)"
  elif [ -z "$val" ];     then st="PASS (co dieu kien)"; act="Ky toi: co dinh gia tri bang file trong /etc/sysctl.d/"
  elif [ "$val" != "1" ]; then st="FAIL"; act="Xu ly ngay (file khai bao sai)"
  elif [[ "$file" == /etc/sysctl.d/* ]]; then st="PASS"; act="Khong can"
  else st="PASS (co dieu kien)"; act="Ky toi: chuyen khai bao vao /etc/sysctl.d/"
  fi
  [ "$st" = "FAIL" ] && FAILS+=("$name:$ip")
  ROWS+=("$name|$ip|$run|${val:--}|${file:--}|$st|$act")
  return 0
}

print_report() {
  { echo "$1 luc $(date '+%F %T')"
    printf '%s\n' "MAY|IP|DANG_CHAY|GIA_TRI_FILE|FILE_KHAI_BAO|KET_QUA|XU_LY" "${ROWS[@]}" \
      | awk -F'|' '{printf "%-5s %-14s %-9s %-12s %-36s %-20s %s\n",$1,$2,$3,$4,$5,$6,$7}'
  } | tee -a "$REPORT"
}

run_audit() {
  ROWS=(); FAILS=(); RC=0
  for h in "${HOSTS[@]}"; do audit_host "${h%%:*}" "${h#*:}" || RC=2; done
  print_report "$1"
  for r in "${ROWS[@]}"; do
    IFS='|' read -r m _ _ _ _ res _ <<< "$r"
    kq 3.3.1.18 "$m" "$res" "xem bao cao"
  done
  if [ "$RC" -eq 0 ] && [ "${#FAILS[@]}" -gt 0 ]; then RC=1; fi
}

remediate() {
  if [ "${#FAILS[@]}" -eq 0 ]; then echo "Khong co may nao can khac phuc."; return 0; fi
  echo; echo "DE XUAT KHAC PHUC (Level 1, xu ly ngay) cho: ${FAILS[*]}"
  echo "  1) Comment dong tcp_syncookies khac 1   2) Tao $CONF = 1   3) sysctl --system"
  read -r -p "Ten admin xac nhan: " ADMIN
  read -r -p "Go 'dong y' de ap dung: " ANS
  if [ "$ANS" != "dong y" ]; then echo "Admin KHONG xac nhan. Dung, khong thay doi gi tren may dich."; return 0; fi
  echo "$(date '+%F %T') | admin=$ADMIN | xac nhan khac phuc: ${FAILS[*]}" | tee -a "$DIR/admin_log_3.3.1.18.txt"
  for item in "${FAILS[@]}"; do
    local name="${item%%:*}" ip="${item#*:}"
    echo "Khac phuc $name ($ip):"
    rssh "$ip" "sudo bash -s" < "$FIX1"
    rcmd "$ip" "sudo mkdir -p /etc/sysctl.d && { grep -qsx 'net.ipv4.tcp_syncookies = 1' $CONF || printf '%s\n' '' 'net.ipv4.tcp_syncookies = 1' | sudo tee -a $CONF >/dev/null; }"
    rcmd "$ip" "sudo sysctl --system | grep -iE 'Applying $CONF|syncookies'"
  done
}

case "$MODE" in
  audit)     run_audit "AUDIT (chi doc)"; exit $RC ;;
  remediate) run_audit "TRUOC KHAC PHUC"
             if [ "$RC" -eq 2 ]; then echo "Co may loi ket noi, dung."; exit 2; fi
             remediate
             run_audit "SAU KHAC PHUC"; exit $RC ;;
  *)         echo "Dung: bash $0 audit|remediate"; exit 64 ;;
esac
