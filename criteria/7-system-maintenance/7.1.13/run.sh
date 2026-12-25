#!/usr/bin/env bash
source ${ROOT:-$HOME/cis}/lib/kq.sh
# ./run.sh audit    
cd "$(dirname "$0")" || exit 1
declare -A IP=( [web]=172.31.26.179 [db]=172.31.25.237 )
KEY="$HOME/labsuser.pem"
on() { ssh -o StrictHostKeyChecking=accept-new -o ConnectTimeout=8 -i "$KEY" "rocky@${IP[$1]}" "sudo bash -s" < "$2"; }

audit_one() {
   local out ns ng lech lala raw="results/raw_$1_$ts.txt"
   out="$(on "$1" audit.sh 2>/dev/null)"; echo "$out" > "$raw"
   ns=$(grep -oP 'List of "\K[0-9]+(?=" SUID)' <<< "$out")
   ng=$(grep -oP 'List of "\K[0-9]+(?=" SGID)' <<< "$out")
   lech=$(grep -c '^LECH_PACKAGE' <<< "$out")
   lala=$(grep -c '^KHONG_THUOC_PACKAGE' <<< "$out")
   if ! grep -q 'RPM CHECK' <<< "$out"; then
      KQ_RES=ERROR; KQ_NOTE="khong doc duoc"; act="Kiem tra ket noi/quyen"
   else
      KQ_RES=PASS_COND; act="Cho admin xac nhan danh sach"
      KQ_NOTE="SUID=${ns:-0} SGID=${ng:-0}; lech package=$lech; khong thuoc package=$lala"
      [ $((lech+lala)) -gt 0 ] && KQ_NOTE="$KQ_NOTE (can dieu tra)"
   fi
   printf '%-4s | %-9s | %-30s | %s\n' "$1" "$KQ_RES" "$act" "$KQ_NOTE"
   grep -E '^(LECH_PACKAGE|KHONG_THUOC_PACKAGE)' <<< "$out" | sed 's/^/        /'
}

case $1 in
   audit)
      mkdir -p results; ts="$(date +%Y%m%d-%H%M%S)"
      out="results/audit_$ts.txt"
      { printf '%-4s | %-9s | %-30s | %s\n' May Ket_qua "Muc xu ly" "Ghi chu"
        for m in web db; do
           audit_one $m
           kq 7.1.13 $m "$KQ_RES" "$KQ_NOTE"
        done; } | tee "$out"
      echo "Chi tiet tung tep: $PWD/results/raw_*_$ts.txt" ;;
   *) echo "Dung: $0 audit"; exit 1 ;;
esac
