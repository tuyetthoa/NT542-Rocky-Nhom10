#!/usr/bin/env bash
source ${ROOT:-$HOME/cis}/lib/kq.sh
# Chạy trên control:  ./run.sh audit   |   ./run.sh fix web   |   ./run.sh fix db
cd "$(dirname "$0")" || exit 1
declare -A IP=( [web]=172.31.26.179 [db]=172.31.25.237 )
KEY="$HOME/labsuser.pem"
on() { ssh -o StrictHostKeyChecking=accept-new -o ConnectTimeout=8 -i "$KEY" "rocky@${IP[$1]}" "sudo bash -s" < "$2"; }

audit_one() {
   local line host val files res act
   line="$(on "$1" audit.sh)"
   IFS='|' read -r host val files res <<< "${line:-$1|?|?|ERROR}"
   case $res in
      PASS)         act="Khong can xu ly" ;;
      PASS_DEFAULT) act="Ky toi: co dinh gia tri bang file" ;;
      FAIL_FILE)    act="Cho admin xac nhan: file dat sai" ;;
      FAIL)         act="Xu ly ngay (sau khi admin xac nhan)" ;;
      *)            act="Kiem tra ket noi/quyen" ;;
   esac
   KQ_RES="$res"; KQ_VAL="$val"
   printf '%-4s | %-18s | %-3s | %-12s | %-36s | %s\n' "$1" "$host" "$val" "$res" "$act" "$files"
}

case $1 in
   audit)
      mkdir -p results
      out="results/audit_$(date +%Y%m%d-%H%M%S).txt"
      { printf '%-4s | %-18s | %-3s | %-12s | %-36s | %s\n' May Hostname Val Ket_qua "Muc xu ly" "File dat tham so"
        audit_one web; kq 1.5.8 web "$KQ_RES" "val=$KQ_VAL"; audit_one db; kq 1.5.8 db "$KQ_RES" "val=$KQ_VAL"; } | tee "$out"
      echo "Da luu: $PWD/$out" ;;
   fix)
      [ -n "${IP[$2]:-}" ] || { echo "Dung: $0 fix web|db"; exit 1; }
      echo "Truoc khi khac phuc:"; audit_one "$2"
      read -rp "Admin xac nhan khac phuc may $2? Go YES: " a
      [ "$a" = YES ] || { echo "Huy, khong thay doi gi."; exit 0; }
      on "$2" remediate.sh || { echo "Khac phuc loi"; exit 1; }
      echo "Sau khi khac phuc:"; audit_one "$2"
      bash health_wp.sh "${IP[web]}" ;;
   *) echo "Dung: $0 audit | fix web|db"; exit 1 ;;
esac
