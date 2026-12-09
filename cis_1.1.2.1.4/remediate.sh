#!/usr/bin/env bash
# CIS 1.1.2.1.4 - khac phuc. Mac dinh dry-run; --apply; --rollback
MODE="${1:-dry-run}"; host="$(hostname)"; log(){ echo "[$host] $*"; }
PREFIX=/etc/fstab.bak-cis-1.1.2.1.4

if [ "$MODE" = "--rollback" ]; then
  bak="$(ls -1t $PREFIX-* 2>/dev/null | head -1)"
  [ -n "$bak" ] || { log "ROLLBACK: khong tim thay ban sao luu"; exit 1; }
  cp -a "$bak" /etc/fstab && systemctl daemon-reload && mount -o remount /tmp \
    || { log "LOI: rollback khong thanh cong"; exit 1; }
  log "ROLLBACK: da khoi phuc /etc/fstab tu $bak"; exit 0
fi
if ! findmnt -kn /tmp >/dev/null 2>&1; then
  log "N/A: /tmp khong phai mount rieng, khong co gi de khac phuc trong pham vi tieu chi"
  log "De xuat: tach /tmp thanh mount rieng (can quan tri vien xac nhan)"; exit 2
fi
if findmnt -kn -o OPTIONS /tmp | grep -qw noexec; then
  log "PASS: /tmp da co noexec, khong can khac phuc"; exit 0
fi
if ! grep -Eq '^[^#]*[[:space:]]/tmp[[:space:]]' /etc/fstab; then
  log "MANUAL: /tmp khong khai bao trong /etc/fstab, can xu ly thu cong"; exit 3
fi
if [ "$MODE" != "--apply" ]; then
  log "DRY-RUN: dong hien tai: $(grep -E '^[^#]*[[:space:]]/tmp[[:space:]]' /etc/fstab)"
  log "DRY-RUN: se them noexec vao cot 4. Khong thay doi gi."; exit 0
fi
bak="$PREFIX-$(date +%Y%m%d%H%M%S)"
cp -a /etc/fstab "$bak" || { log "LOI: khong sao luu duoc fstab"; exit 1; }
awk '$0 !~ /^#/ && $2=="/tmp" && $4 !~ /(^|,)noexec(,|$)/ {$4=$4",noexec"} {print}' "$bak" > /etc/fstab
systemctl daemon-reload
mount -o remount /tmp
if findmnt -kn -o OPTIONS /tmp | grep -qw noexec; then
  log "APPLIED: da them noexec; ban sao luu: $bak"; exit 0
fi
log "LOI: remount khong dat noexec, da khoi phuc fstab"
cp -a "$bak" /etc/fstab; systemctl daemon-reload; exit 1
