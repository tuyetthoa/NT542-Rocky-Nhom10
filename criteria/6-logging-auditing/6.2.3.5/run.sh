#!/usr/bin/env bash
source ${ROOT:-$HOME/cis}/lib/kq.sh
[ -f ${ROOT:-$HOME/cis}/config/env.sh ] && source ${ROOT:-$HOME/cis}/config/env.sh
cd "$(dirname "$0")" || exit 1
declare -A IP=( [web]="${WEB:-172.31.26.179}" [db]="${DB:-172.31.25.237}" )
KEY="${KEY:-$HOME/labsuser.pem}"
on() { ssh -o StrictHostKeyChecking=accept-new -o ConnectTimeout=8 -i "$KEY" "rocky@${IP[$1]}" "sudo bash -s" < "$2"; }

for m in web db; do
  out="$(on "$m" audit.sh 2>/dev/null)"
  st="${out%%|*}"; note="${out#*|}"
  [ -z "$out" ] && { st="ERROR"; note="loi ket noi SSH"; }
  kq 6.2.3.5 "$m" "$st" "$note"
done
