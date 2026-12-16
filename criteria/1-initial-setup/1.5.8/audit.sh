#!/usr/bin/env bash
# CIS 1.5.8 - chỉ đọc, chạy qua stdin: ssh may "sudo bash -s" < audit.sh
export LC_ALL=C PATH="$PATH:/usr/sbin:/sbin"
key='kernel[./]randomize_va_space'
run="$(sysctl -n kernel.randomize_va_space 2>/dev/null)"
sd="$(readlink -e /usr/lib/systemd/systemd-sysctl || readlink -e /lib/systemd/systemd-sysctl)"
if [ -z "$run" ] || [ -z "$sd" ] || ! cfg="$("$sd" --cat-config)"; then
   echo "$(hostname)|?|?|ERROR"; exit 2
fi
good=() bad=() seen=" "
while read -r f; do
   f="$(readlink -e "$f")" || continue
   [[ $seen == *" $f "* ]] && continue
   seen+="$f "
   v="$(sed -nE "s/^[[:space:]]*-?${key}[[:space:]]*=[[:space:]]*([^[:space:]#]+).*/\1/p" "$f" | tail -n 1)"
   [ -z "$v" ] && continue
   if [ "$v" = 2 ]; then good+=("$f=$v"); else bad+=("$f=$v"); fi
done < <(sed -nE 's/^# (\/.*\.conf)$/\1/p' <<< "$cfg"; echo /etc/sysctl.conf)
if   [ "$run" != 2 ];       then res=FAIL
elif [ ${#bad[@]} -gt 0 ];  then res=FAIL_FILE
elif [ ${#good[@]} -eq 0 ]; then res=PASS_DEFAULT
else res=PASS; fi
all=("${bad[@]}" "${good[@]}")
echo "$(hostname)|$run|${all[*]:-khong co}|$res"
[[ $res == PASS* ]]
