#!/usr/bin/env bash
# Dung: sudo bash -s -- <DRY|APPLY> hanh_dong:duong_dan ...
mode="$1"; shift
for a in "$@"; do
   act="${a%%:*}"; f="${a#*:}"
   [ -e "$f" ] || { echo "BO QUA: $f khong ton tai"; continue; }
   case "$act" in
      remove) cmd=(rm -f -- "$f") ;;
      unsuid) cmd=(chmod u-s -- "$f") ;;
      unsgid) cmd=(chmod g-s -- "$f") ;;
      *) echo "BO QUA: hanh dong khong hop le: $a"; continue ;;
   esac
   if [ "$act" = remove ] && rpm -qf "$f" >/dev/null 2>&1; then
      echo "TU CHOI: $f thuoc package, khong xoa"; continue
   fi
   if [ "$mode" = APPLY ]; then
      before="$(stat -Lc '%#a %U:%G' "$f")"
      "${cmd[@]}" && echo "DA AP DUNG: $act $f (truoc do: $before)"
   else
      echo "DRY-RUN: se chay: ${cmd[*]}"
   fi
done
