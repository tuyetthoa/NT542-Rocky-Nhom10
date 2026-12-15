#!/usr/bin/env bash
# CIS 1.5.8 - CÓ thay đổi máy đích, chỉ chạy sau khi admin xác nhận
set -e
export LC_ALL=C PATH="$PATH:/usr/sbin:/sbin"
key='kernel[./]randomize_va_space'
bk="/root/cis-backup-1.5.8-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$bk" /etc/sysctl.d
for f in /etc/sysctl.conf /etc/sysctl.d/*.conf; do
   f="$(readlink -e "$f")" || continue
   if grep -E "^[[:space:]]*-?${key}[[:space:]]*=" "$f" | grep -qvE "=[[:space:]]*2[[:space:]]*$"; then
      cp -p "$f" "$bk/"
      sed -i -E "/^[[:space:]]*-?${key}[[:space:]]*=[[:space:]]*2[[:space:]]*$/!{/^[[:space:]]*-?${key}[[:space:]]*=/s/^/# /}" "$f"
      echo "Da comment dong sai trong $f"
   fi
done
t=/etc/sysctl.d/60-kernel_sysctl.conf
if ! grep -qsE "^[[:space:]]*${key}[[:space:]]*=[[:space:]]*2[[:space:]]*$" "$t"; then
   if [ -f "$t" ]; then cp -p "$t" "$bk/"; fi
   printf '\n%s\n' "kernel.randomize_va_space = 2" >> "$t"
   echo "Da them dong = 2 vao $t"
fi
sysctl --system > /dev/null
echo "Ban sao luu: $bk"
