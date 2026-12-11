#!/usr/bin/env bash
# Dung: playbook.sh         audit -> bang 1 -> admin xac nhan -> khac phuc FAIL -> audit lai -> bang 2
#       playbook.sh audit   chi audit (doc), in bang 1
CIS="$HOME/cis"; CONF="$CIS/playbook.conf"; LOG="$CIS/reports/playbook_admin_log.txt"
MODE="${1:-full}"; mkdir -p "$CIS/reports"
[ -f "$CIS/env.sh" ] && source "$CIS/env.sh"

declare -A NAME DIR ACMD FCMD ST_B ST_A NOTE_B NOTE_A
IDS=(); KEYS=()

while IFS='|' read -r id name dir acmd fcmd; do
  [[ -z $id || $id == \#* ]] && continue
  IDS+=("$id"); NAME[$id]="$name"; DIR[$id]="${dir/#\~/$HOME}"; ACMD[$id]="$acmd"; FCMD[$id]="$fcmd"
done < "$CONF"

col() { case "$1" in
  PASS) printf '\033[32m%s\033[0m' "$1" ;;
  "PASS có điều kiện") printf '\033[33m%s\033[0m' "$1" ;;
  FAIL) printf '\033[31m%s\033[0m' "$1" ;;
  *) printf '\033[35m%s\033[0m' "${1:--}" ;;
esac; }

add_key() { local k; for k in "${KEYS[@]}"; do [ "$k" = "$1" ] && return; done; KEYS+=("$1"); }

run_audit() {  # in cac dong KQ cua tieu chi $1
  local id="$1" out
  out="$(cd "${DIR[$id]}" && timeout 600 bash -c "${ACMD[$id]}" 2>&1 </dev/null)"
  grep "^KQ|$id|" <<< "$out"
}

audit_ids() {  # $1=mang trang thai $2=mang ghi chu, con lai la cac ID
  local -n S=$1 N=$2; shift 2
  local id kq kid may st note got
  for id in "$@"; do
    got=0
    while IFS='|' read -r kq kid may st note; do
      S["$id|$may"]="$st"; N["$id|$may"]="$note"; add_key "$id|$may"; got=1
    done < <(run_audit "$id")
    if [ $got = 0 ]; then S["$id|?"]="ERROR"; N["$id|?"]="khong co dong KQ"; add_key "$id|?"; fi
  done
}

summary() {
  local -n S=$1; local k p=0 c=0 f=0 e=0
  for k in "${KEYS[@]}"; do
    case "${S[$k]:-}" in PASS) ((p++));; "PASS có điều kiện") ((c++));; FAIL) ((f++));; *) ((e++));; esac
  done
  echo; echo "Tong ${#KEYS[@]} muc | PASS: $p | PASS co dieu kien: $c | FAIL: $f | ERROR: $e"
}

hdr() { printf '\n%s\n%-11s %-5s %-58s %s\n' "$1" "ID" "May" "Ten tieu chi" "Trang thai"; printf '%0.s-' {1..95}; echo; }

table1() {
  hdr "BANG 1 - TRUOC KHAC PHUC"; local k id
  for k in "${KEYS[@]}"; do
    id="${k%%|*}"; printf '%-11s %-5s %-58s ' "$id" "${k#*|}" "${NAME[$id]:0:56}"; col "${ST_B[$k]}"; echo
  done
  summary ST_B
}

table2() {
  hdr "BANG 2 - SAU KHAC PHUC (truoc -> sau)"; local k id
  for k in "${KEYS[@]}"; do
    id="${k%%|*}"; printf '%-11s %-5s %-58s ' "$id" "${k#*|}" "${NAME[$id]:0:56}"
    col "${ST_B[$k]:--}"; printf ' -> '; col "${ST_A[$k]:--}"; echo
  done
  summary ST_A
}

failhosts() { local k out=""; for k in "${KEYS[@]}"; do [[ $k == "$1|"* && ${ST_B[$k]} == FAIL ]] && out+="${k#*|} "; done; echo "${out% }"; }

echo "Dang audit ${#IDS[@]} tieu chi (chi doc)..."
audit_ids ST_B NOTE_B "${IDS[@]}"
table1
[ "$MODE" = audit ] && exit 0

FIX_IDS=(); MANUAL_IDS=()
for id in "${IDS[@]}"; do
  [ -n "$(failhosts "$id")" ] || continue
  if [ -n "${FCMD[$id]}" ] && [ "${FCMD[$id]}" != "-" ]; then FIX_IDS+=("$id"); else MANUAL_IDS+=("$id"); fi
done
if [ ${#FIX_IDS[@]} -eq 0 ] && [ ${#MANUAL_IDS[@]} -eq 0 ]; then echo; echo "Khong co tieu chi FAIL, khong can khac phuc."; exit 0; fi
if [ ${#MANUAL_IDS[@]} -gt 0 ]; then echo; echo "FAIL nhung can xu ly thu cong (khong tu sua): ${MANUAL_IDS[*]}"; fi
[ ${#FIX_IDS[@]} -eq 0 ] && exit 0

echo; echo "DE XUAT KHAC PHUC (can admin xac nhan):"
for id in "${FIX_IDS[@]}"; do echo "  - $id: ${NAME[$id]} (may: $(failhosts "$id"))"; done
read -r -p "Ten admin xac nhan: " ADMIN
re='^[A-Za-z0-9._ -]+$'; [[ $ADMIN =~ $re ]] || { echo "Ten khong hop le. Dung."; exit 1; }
read -r -p "Go 'dong y' de ap dung: " ANS
[ "$ANS" = "dong y" ] || { echo "Admin KHONG xac nhan. Dung, khong thay doi gi tren may dich."; exit 0; }
echo "$(date '+%F %T') | admin=$ADMIN | khac phuc: ${FIX_IDS[*]}" >> "$LOG"

for id in "${FIX_IDS[@]}"; do
  hosts="$(failhosts "$id")"; cmd="${FCMD[$id]}"
  cmd="${cmd//\{ADMIN\}/$ADMIN}"; cmd="${cmd//\{FAILHOSTS\}/$hosts}"
  echo; echo "### Khac phuc $id ($hosts)"
  ( cd "${DIR[$id]}" && timeout 600 bash -c "$cmd" </dev/null ) 2>&1 | tee -a "$CIS/reports/playbook_fix_$(date +%Y%m%d).log"
done

echo; echo "Dang audit lai cac tieu chi vua khac phuc..."
for k in "${KEYS[@]}"; do ST_A[$k]="${ST_B[$k]}"; done
audit_ids ST_A NOTE_A "${FIX_IDS[@]}"
table2

if [ -n "${WEB:-}" ] && [ -f "$CIS/healthcheck_wp.sh" ]; then
  echo; echo "== Kiem tra dich vu WordPress =="; bash "$CIS/healthcheck_wp.sh" "$WEB"
fi
