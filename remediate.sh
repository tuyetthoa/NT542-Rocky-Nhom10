#!/usr/bin/env bash
cd "$(dirname "$0")"
[ -z "$cis" ] && { echo 'Chua co danh sach: cis="ID,ID" ./remediate.sh'; exit 1; }
echo "Khac phuc tren 2 may: web, db"
echo "CIS: $cis"
read -rp "Nhap yes de tiep tuc, Enter de huy: " a
[ "$a" = "yes" ] || { echo "Da huy."; exit 0; }
for id in ${cis//,/ }; do
  echo " $id "
  if [ -f "$id/fix.sh" ]; then
    for h in web db; do bash "$id/fix.sh" "$h" -y; done
  else
    (cd "$id" && ./run.sh fix web db)
  fi
done
