#!/usr/bin/env bash
source ${ROOT:-$HOME/cis}/lib/kq.sh
# Chay tu may control:
#   ./run.sh audit | baseline | health
#   ./run.sh remediate [--apply --admin "Ten"]
#   ./run.sh rollback --admin "Ten"
set -o pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"; OUT="$DIR/out"; mkdir -p "$OUT"
KEY="${KEY:-$HOME/labsuser.pem}"
WEB="${WEB:-172.31.26.179}"; DB="${DB:-172.31.25.237}"
SSH="ssh -o StrictHostKeyChecking=accept-new -o BatchMode=yes -i $KEY"
TS="$(date +%Y%m%d-%H%M%S)"

audit() {
  local file="$OUT/${1}_$TS.txt" line res det act
  line="$($SSH rocky@"$WEB" "sudo bash -s" < "$DIR/audit.sh" 2>&1)"
  res="$(sed -n 's/.*RESULT=\([A-Z]*\).*/\1/p' <<<"$line")"
  det="$(sed -n 's/.*DETAIL="\(.*\)"/\1/p' <<<"$line")"
  case "$res" in
    PASS) act="Khong can xu ly" ;;
    FAIL) act="Xu ly ngay (can admin xac nhan)" ;;
    NA)   if [[ "$det" == *noexec=khong* ]]; then act="Ky toi, cho admin xac nhan tach /tmp"; else act="Khong can xu ly"; fi ;;
    *)    res="LOI"; det="$line"; act="Kiem tra ket noi/script" ;;
  esac
  { echo "Tieu chi 1.1.2.1.4 (Level 1) - $(date '+%F %T')"
    printf '%-6s %-7s %s\n' MAY KETQUA CHI_TIET web "$res" "$det"
    echo "De xuat xu ly: $act"; } | tee "$file"
  case "$res" in
    NA) if [[ "$det" == *noexec=khong* ]]; then st="PASS có điều kiện"; else st="PASS"; fi ;;
    *)  st="$res" ;;
  esac
  kq 1.1.2.1.4 web "$st" "$det"
  echo "Da luu: $file"
}
health() {
  local a=0 st port
  echo "== Health check ($1) =="
  $SSH rocky@"$WEB" "sudo bash -s" < "$DIR/${ROOT:-$HOME/cis}/lib/healthcheck_wp.sh" || a=1
  st="$($SSH rocky@"$DB" 'systemctl is-active mariadb')"
  port="$($SSH rocky@"$DB" "ss -ltn | grep -c ':3306 '")"
  printf '%-34s %s\n' "mariadb (may db)" "$st" "So socket nghe cong 3306" "$port"
  [ "$st" = active ] && [ "${port:-0}" -ge 1 ] || a=1
  return $a
}
rem() { $SSH rocky@"$WEB" "sudo bash -s -- $1" < "$DIR/remediate.sh"; }
restart_php() { $SSH rocky@"$WEB" "sudo systemctl restart php-fpm" && echo "[web] da restart php-fpm"; }

remediate() {
  local apply=0 admin="" res log="$OUT/remediate_$TS.log"
  while [ $# -gt 0 ]; do
    case "$1" in --apply) apply=1 ;; --admin) shift; admin="${1:-}" ;; esac
    [ $# -gt 0 ] && shift
  done
  [ $apply -eq 1 ] || { echo "== DRY-RUN (khong thay doi he thong) =="; rem ""; return 0; }
  [ -n "$admin" ] || { echo "TU CHOI: can --admin \"Ten quan tri vien\" de xac nhan"; return 1; }
  ls "$OUT"/baseline_*.txt >/dev/null 2>&1 || { echo "TU CHOI: chua co baseline"; return 1; }
  { echo "Thoi gian: $(date '+%F %T')"; echo "Admin xac nhan: $admin"; } | tee "$log"
  health truoc | tee -a "$log" || { echo "DUNG: health truoc khi sua da loi" | tee -a "$log"; return 1; }
  res="$(rem --apply 2>&1)"; echo "$res" | tee -a "$log"
  grep -q 'APPLIED:' <<<"$res" || { echo "KET QUA: khong co thay doi nao duoc ap dung" | tee -a "$log"; return 1; }
  restart_php | tee -a "$log"
  if health sau | tee -a "$log"; then
    echo "KET QUA: khac phuc xong, health check dat" | tee -a "$log"
  else
    echo "HEALTH LOI -> ROLLBACK" | tee -a "$log"
    rem --rollback | tee -a "$log"; restart_php | tee -a "$log"; return 1
  fi
}
rollback() {
  [ "${1:-}" = "--admin" ] && [ -n "${2:-}" ] || { echo "TU CHOI: can --admin \"Ten\""; return 1; }
  echo "Admin xac nhan rollback: $2"
  rem --rollback && restart_php && health "sau rollback"
}
case "${1:-}" in
  audit) audit audit ;;
  baseline) audit baseline ;;
  health) health thu-cong ;;
  remediate) shift; remediate "$@" ;;
  rollback) shift; rollback "$@" ;;
  *) echo "Dung: $0 audit|baseline|health|remediate [--apply --admin \"Ten\"]|rollback --admin \"Ten\"" ;;
esac
