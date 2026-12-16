#!/usr/bin/env bash
cd "$(dirname "$0")/results"
echo "ID          May  Truoc    -> Sau"
awk '$1 ~ /^[0-9]+\./ && ($2=="web" || $2=="db") {
  s = ($NF=="PASS" || $NF=="FAIL" || $NF=="ERROR") ? $NF : "PASS_DK"
  k = $1 " " $2
  if (FNR==NR) t[k]=s
  else if (t[k]!=s) printf "%-11s %-4s %-8s -> %s\n", $1, $2, t[k], s
}' truoc.txt sau.txt
echo
echo -n "Truoc: "; grep '^Tong' truoc.txt
echo -n "Sau:   "; grep '^Tong' sau.txt
