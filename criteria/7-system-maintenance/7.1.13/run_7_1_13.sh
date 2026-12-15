#!/usr/bin/env bash
# Chay tren control.
#   ./run_7_1_13.sh audit
#   ./run_7_1_13.sh baseline
#   ./run_7_1_13.sh remediate FILE [--apply --admin TEN]
DIR="$(cd "$(dirname "$0")" && pwd)"
RAW="$DIR/raw"; BASE="$DIR/baseline"; REP="$DIR/reports"
mkdir -p "$RAW" "$BASE" "$REP"
: "${S:?Chua co bien S (lenh ssh toi web)}"
ts="$(date +%Y%m%d_%H%M%S)"
RAWF="$RAW/web_${ts}.txt"; BF="$BASE/web.base"

collect() {
  if ! $S "sudo bash -s" < "$DIR/audit_7_1_13.sh" > "$RAWF" 2> "$RAWF.err" || ! grep -q '^END|' "$RAWF"; then
    echo "KET LUAN: LOI (khong thu thap duoc du lieu, xem $RAWF.err)"; return 2
  fi
}

render() {
  awk -F'|' -v bf="$1" '
  FILENAME==bf { b[$1]=$2"|"$3"|"$4"|"$5; hb=1; next }
  $1=="HOST" { printf "May: %s  Thoi diem: %s\n", $2, $3
               printf "%-42s %-9s %-5s %-10s %-34s %s\n", "TEP","LOAI","MODE","CHU:NHOM","PACKAGE","TRANG THAI"; next }
  $1=="ITEM" {
    f=$2; n++; seen[f]=1
    if ($3 ~ /SUID/) ns++
    if ($3 ~ /SGID/) ng++
    st="HOP LE"
    if ($6=="NONE") st="LA (khong thuoc package)"
    else if ($7!="OK") st="LECH (rpm -V " $7 ")"
    else if (hb && !(f in b)) st="MOI SO VOI MOC"
    else if (hb && b[f]!=($3"|"$4"|"$5"|"$8)) st="DOI SO VOI MOC"
    if (st!="HOP LE") bad++
    printf "%-42s %-9s %-5s %-10s %-34s %s\n", f, $3, $4, $5, substr($6,1,34), st
  }
  END {
    for (k in b) if (!(k in seen)) { miss++; printf "VANG MAT SO VOI MOC: %s\n", k }
    printf "Tong: %d tep (SUID=%d, SGID=%d), bat thuong=%d, vang mat=%d\n", n, ns, ng, bad, miss
    if (bad>0 || miss>0) print "KET LUAN: CAN DIEU TRA"
    else if (hb) print "KET LUAN: DAT (khop moc chuan)"
    else print "KET LUAN: DAT CO DIEU KIEN (chua co moc chuan, cho admin xac nhan)"
  }' "$1" "$2"
}

case "${1:-audit}" in
  audit)
    collect || exit 2
    bf=/dev/null; [ -s "$BF" ] && bf="$BF"
    rep="$REP/7.1.13_web_${ts}.txt"
    render "$bf" "$RAWF" | tee "$rep"
    grep -q 'CAN DIEU TRA' "$rep" && exit 1
    exit 0 ;;
  baseline)
    collect || exit 2
    render /dev/null "$RAWF"
    if awk -F'|' '$1=="ITEM" && ($6=="NONE" || $7!="OK"){x=1} END{exit !x}' "$RAWF"; then
      echo "TU CHOI lap moc: con tep LA hoac LECH, xu ly truoc"; exit 1
    fi
    read -r -p "Admin xac nhan danh sach tren? Nhap ten (de trong de huy): " adm
    [ -z "$adm" ] && { echo "Da huy, khong luu moc"; exit 1; }
    awk -F'|' '$1=="ITEM"{print $2"|"$3"|"$4"|"$5"|"$8}' "$RAWF" > "$BF"
    echo "$adm $ts" > "$BASE/web.signoff"
    echo "Da luu moc chuan ($(wc -l < "$BF") tep), admin: $adm" ;;
  remediate)
    list="$2"; mode=DRY; adm=""
    shift 2 2>/dev/null
    while [ $# -gt 0 ]; do
      case "$1" in --apply) mode=APPLY ;; --admin) adm="$2"; shift ;; esac
      shift
    done
    [ -f "$list" ] || { echo "Khong thay file danh sach"; exit 2; }
    [ "$mode" = APPLY ] && [ -z "$adm" ] && { echo "Can them --admin TEN de ap dung"; exit 2; }
    acts=()
    while IFS= read -r line || [ -n "$line" ]; do
      [[ -z "$line" || "$line" == \#* ]] && continue
      [[ "$line" =~ ^(remove|unsuid|unsgid):/[A-Za-z0-9._/+-]+$ ]] || { echo "Dong khong hop le: $line"; exit 2; }
      acts+=("$line")
    done < "$list"
    { echo "May: web  Che do: $mode  Admin: ${adm:-(dry-run)}  Luc: $ts"
      $S "sudo bash -s -- $mode ${acts[*]}" < "$DIR/remediate_7_1_13.sh"
    } | tee "$REP/remediation_${ts}.log" ;;
  *) echo "Dung: $0 audit | baseline | remediate FILE [--apply --admin TEN]"; exit 2 ;;
esac
