#!/usr/bin/env bash
source ${ROOT:-$HOME/cis}/lib/kq.sh
# ./run.sh audit | ./run.sh fix web | ./run.sh fix db
cd "$(dirname "$0")" || exit 1
declare -A IP=( [web]=172.31.26.179 [db]=172.31.25.237 )
KEY="$HOME/labsuser.pem"
on() { ssh -o StrictHostKeyChecking=accept-new -o ConnectTimeout=8 -i "$KEY" "rocky@${IP[$1]}" "sudo bash -s" < "$2"; }

audit_one() {
   local out bad act
   out="$(on "$1" audit.sh 2>/dev/null)"
   bad="$(grep -v '^TMP_MOUNT=' <<< "$out")"
   if   grep -q '^TMP_MOUNT=no' <<< "$out";  then KQ_RES=PASS; KQ_NOTE="khong ap dung: /tmp khong phai phan vung rieng"; act="Khong can xu ly"
   elif grep -q '^TMP_MOUNT=yes' <<< "$out" && [ -z "$bad" ]; then KQ_RES=PASS; KQ_NOTE="/tmp co noexec"; act="Khong can xu ly"
   elif grep -q '^TMP_MOUNT=yes' <<< "$out"; then KQ_RES=FAIL; KQ_NOTE="/tmp khong co noexec"; act="Xu ly ngay (sau khi admin xac nhan)"
   else KQ_RES=ERROR; KQ_NOTE="khong doc duoc"; act="Kiem tra ket noi/quyen"; fi
   printf '%-4s | %-9s | %-36s | %s\n' "$1" "$KQ_RES" "$act" "$KQ_NOTE"
}

case $1 in
   audit)
      mkdir -p results
      out="results/audit_$(date +%Y%m%d-%H%M%S).txt"
      { printf '%-4s | %-9s | %-36s | %s\n' May Ket_qua "Muc xu ly" "Ghi chu"
        for m in web db; do
           audit_one $m
           kq 1.1.2.1.4 $m "$KQ_RES" "$KQ_NOTE"
        done; } | tee "$out"
      echo "Da luu: $PWD/$out" ;;
   fix)
      [ -n "${IP[$2]:-}" ] || { echo "Dung: $0 fix web|db"; exit 1; }
      echo "Truoc khi khac phuc:"; audit_one "$2"
      read -rp "Admin xac nhan khac phuc may $2? Go YES: " a
      [ "$a" = YES ] || { echo "Huy, khong thay doi gi."; exit 0; }
      on "$2" remediate.sh || { echo "Khac phuc loi"; exit 1; }
      [ "$2" = web ] && ssh -i "$KEY" "rocky@${IP[web]}" "sudo systemctl restart php-fpm"
      echo "Sau khi khac phuc:"; audit_one "$2"
      bash health_wp.sh "${IP[web]}" ;;
   *) echo "Dung: $0 audit | fix web|db"; exit 1 ;;
esac
