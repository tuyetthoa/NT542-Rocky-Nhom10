#!/usr/bin/env bash
DIR="$(cd "$(dirname "$0")" && pwd)"
source ${ROOT:-$HOME/cis}/lib/kq.sh
# Chay tren control: audit web va db, ghi bao cao tai control
source ${ROOT:-$HOME/cis}/config/hosts.conf
mkdir -p "${ROOT:-$HOME/cis}/results"
OUT=${ROOT:-$HOME/cis}/results/7.1.5_$(date +%Y%m%d_%H%M%S).txt
echo "Tieu chi|May|Ket qua|Chi tiet" | tee "$OUT"
rc_all=0
for ip in "$WEB" "$DB"; do
  ssh -o StrictHostKeyChecking=accept-new -i "$KEY" rocky@"$ip" "sudo bash -s" < $DIR/7.1.5_audit.sh | tee -a "$OUT"
  [ "${PIPESTATUS[0]}" -ne 0 ] && rc_all=1
done
tail -n +2 "$OUT" | awk -F'|' 'NF>=4' | while IFS='|' read -r id m res det; do
  kq 7.1.5 "$m" "$res" "$det"
done
echo "Bao cao: $OUT"
exit $rc_all
