#!/usr/bin/env bash
source ${ROOT:-$HOME/cis}/lib/kq.sh
# CIS 7.1.13 - chay tren control:  ./run.sh audit | ./run.sh baseline | ./run.sh fix
cd "$(dirname "$0")" || exit 1
. ${ROOT:-$HOME/cis}/config/env.sh
mkdir -p results baseline
BF="baseline/web.base"
ts="$(date +%Y%m%d-%H%M%S)"
RAW="results/raw_${ts}.txt"

collect() {
   $SSH "sudo bash -s" < audit.sh > "$RAW" 2> "$RAW.err" && grep -q '^END|' "$RAW"
}

show() {
   local bf=/dev/null
   [ -s "$BF" ] && bf="$BF"
   awk -F'|' -v bf="$bf" '
   FILENAME==bf { b[$1]=$2"|"$3"|"$4"|"$5; hb=1; next }
   $1=="HOST" { host=$2; next }
   $1=="ITEM" {
      f=$2; seen[f]=1
      if ($3 ~ /SUID/) ns++
      if ($3 ~ /SGID/) ng++
      why=""
      if ($6=="NONE") why="khong thuoc package"
      else if ($7!="OK") why="lech package (rpm -V " $7 ")"
      else if (hb && !(f in b)) why="moi so voi moc"
      else if (hb && b[f]!=($3"|"$4"|"$5"|"$8)) why="doi so voi moc"
      if (why!="") { bad++; list = list "  " f " [" $4 " " $5 "] : " why "\n" }
   }
   END {
      for (k in b) if (!(k in seen)) { bad++; list = list "  " k " : co trong moc nhung khong con SUID/SGID\n" }
      if (bad) { res="CAN_DIEU_TRA"; act="Xu ly ngay (sau khi admin xac nhan)" }
      else if (hb) { res="PASS"; act="Khong can xu ly" }
      else { res="PASS_CO_DIEU_KIEN"; act="Cho admin xac nhan danh sach" }
      printf "%-4s | %-8s | %-4s | %-4s | %-10s | %-17s | %s\n", "May","Hostname","SUID","SGID","Bat_thuong","Ket_qua","Muc xu ly"
      printf "%-4s | %-8s | %-4d | %-4d | %-10d | %-17s | %s\n", "web",host,ns,ng,bad,res,act
      if (bad) printf "Tep can xem:\n%s", list
   }' "$bf" "$RAW"
}

kq_713() {
   local bad
   bad=$(awk -F'|' '$1=="ITEM" && ($6=="NONE" || $7!="OK"){c++} END{print c+0}' "$RAW")
   if [ "$bad" -gt 0 ]; then kq 7.1.13 web FAIL "$bad tep la hoac lech package"
   elif [ -s "$BF" ]; then kq 7.1.13 web PASS "khop moc da duyet"
   else kq 7.1.13 web "PASS có điều kiện" "chua co moc admin duyet"; fi
}
audit() {
   if ! collect; then echo "web | ERROR | Kiem tra ket noi/quyen (xem $RAW.err)"; kq 7.1.13 web ERROR "ket noi/quyen"; return 2; fi
   show | tee "results/audit_${ts}.txt"
   kq_713
}

case $1 in
   audit)
      audit || exit 2
      echo "Chi tiet tung tep: $PWD/$RAW" ;;
   baseline)
      audit || exit 2
      if awk -F'|' '$1=="ITEM" && ($6=="NONE" || $7!="OK"){x=1} END{exit !x}' "$RAW"; then
         echo "Con tep la hoac lech package, khong lap moc."; exit 1
      fi
      awk -F'|' '$1=="ITEM"{printf "%-45s %-5s %-6s %-10s %s\n",$2,$3,$4,$5,$6}' "$RAW"
      read -rp "Admin xac nhan danh sach tren la hop le? Go YES: " a
      [ "$a" = YES ] || { echo "Huy, khong luu moc."; exit 0; }
      awk -F'|' '$1=="ITEM"{print $2"|"$3"|"$4"|"$5"|"$8}' "$RAW" > "$BF"
      echo "Da luu moc: $(wc -l < "$BF") tep ($ts)" ;;
   fix)
      [ -s approved.txt ] || { echo "Chua co approved.txt (moi dong: remove|unsuid|unsgid:/duong/dan)"; exit 1; }
      acts=()
      while IFS= read -r l || [ -n "$l" ]; do
         [[ -z $l || $l == \#* ]] && continue
         [[ $l =~ ^(remove|unsuid|unsgid):/[A-Za-z0-9._/+-]+$ ]] || { echo "Dong khong hop le: $l"; exit 1; }
         acts+=("$l")
      done < approved.txt
      echo "Truoc khi khac phuc:"; audit || exit 2
      echo "Du kien:"; $SSH "sudo bash -s -- DRY ${acts[*]}" < remediate.sh
      read -rp "Admin xac nhan khac phuc may web? Go YES: " a
      [ "$a" = YES ] || { echo "Huy, khong thay doi gi."; exit 0; }
      $SSH "sudo bash -s -- APPLY ${acts[*]}" < remediate.sh | tee "results/fix_${ts}.log"
      sleep 1; ts="$(date +%Y%m%d-%H%M%S)"; RAW="results/raw_${ts}.txt"
      echo "Sau khi khac phuc:"; audit
      bash ${ROOT:-$HOME/cis}/lib/healthcheck_wp.sh "$WEB" ;;
   *) echo "Dung: $0 audit | baseline | fix"; exit 1 ;;
esac
