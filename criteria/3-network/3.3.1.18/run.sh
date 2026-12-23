#!/usr/bin/env bash
source ${ROOT:-$HOME/cis}/lib/kq.sh
# ./run.sh audit | ./run.sh fix web | ./run.sh fix db
cd "$(dirname "$0")" || exit 1
declare -A IP=( [web]=172.31.26.179 [db]=172.31.25.237 )
KEY="$HOME/labsuser.pem"
on() { ssh -o StrictHostKeyChecking=accept-new -o ConnectTimeout=8 -i "$KEY" "rocky@${IP[$1]}" "sudo bash -s" < "$2"; }

audit_one() {
   local out vals act
   out="$(on "$1" audit.sh 2>/dev/null)"
   KQ_VAL="$(grep -oP '^net\.ipv4\.tcp_syncookies = \K\S+' <<< "$out")"
   vals="$(grep -oP '^ - "net\.ipv4\.tcp_syncookies = \K[^"]+' <<< "$out")"
   KQ_FILES="$(grep -oP '^\s+"\K/[^"]+' <<< "$out" | paste -sd, -)"
   if   [ -z "$KQ_VAL" ];        then KQ_RES=ERROR
   elif [ "$KQ_VAL" != 1 ];      then KQ_RES=FAIL
   elif [ -z "$vals" ];          then KQ_RES=PASS_COND
   elif grep -qvx 1 <<< "$vals"; then KQ_RES=FAIL
   else KQ_RES=PASS; fi
   case $KQ_RES in
      PASS)      act="Khong can xu ly" ;;
      PASS_COND) act="Ky toi: co dinh gia tri bang file" ;;
      FAIL)      act="Xu ly ngay (sau khi admin xac nhan)" ;;
      *)         act="Kiem tra ket noi/quyen" ;;
   esac
   printf '%-4s | %-4s | %-9s | %-36s | %s\n' "$1" "${KQ_VAL:-?}" "$KQ_RES" "$act" "${KQ_FILES:-khong co}"
}

case $1 in
   audit)
      mkdir -p results
      out="results/audit_$(date +%Y%m%d-%H%M%S).txt"
      { printf '%-4s | %-4s | %-9s | %-36s | %s\n' May Val Ket_qua "Muc xu ly" "File dat tham so"
        for m in web db; do
           audit_one $m
           kq 3.3.1.18 $m "$KQ_RES" "val=$KQ_VAL file=${KQ_FILES:-khong co}"
        done; } | tee "$out"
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
