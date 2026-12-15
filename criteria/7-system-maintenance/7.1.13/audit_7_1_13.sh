#!/usr/bin/env bash
# CHI DOC. Chay tren may dich qua stdin. In cac dong HOST, ITEM, END
a_files=()
while IFS= read -r l_mount; do
   while IFS= read -r -d $'\0' l_file; do
      a_files+=("$l_file")
   done < <(find "$l_mount" -xdev -type f \( -perm -2000 -o -perm -4000 \) -print0 2>/dev/null)
done < <(findmnt -Dkerno fstype,target,options | awk '($1 !~ /^\s*(nfs|proc|smb|vfat|iso9660|efivarfs|selinuxfs)/ && $2 !~ /^\/run\/user\// && $3 !~/noexec/ && $3 !~/nosuid/) {print $2}')
printf 'HOST|%s|%s\n' "$(hostname)" "$(date -Is)"
declare -A a_vcache
n=0
while IFS= read -r f; do
   [ -n "$f" ] && [ -e "$f" ] || continue
   l_mode="$(stat -Lc '%#a' "$f")"
   t=""
   [ $(( l_mode & 04000 )) -gt 0 ] && t="SUID"
   [ $(( l_mode & 02000 )) -gt 0 ] && t="${t:+$t+}SGID"
   own="$(stat -Lc '%U:%G' "$f")"
   if pkg="$(rpm -qf "$f" 2>/dev/null)"; then pkg="${pkg%%$'\n'*}"; else pkg="NONE"; fi
   v="OK"
   if [ "$pkg" != "NONE" ]; then
      [ -z "${a_vcache[$pkg]+x}" ] && a_vcache[$pkg]="$(rpm -V "$pkg" 2>/dev/null)"
      l_flag="$(awk -v p="$f" '$NF==p {print $1; exit}' <<< "${a_vcache[$pkg]}")"
      [ -n "$l_flag" ] && v="$l_flag"
   fi
   printf 'ITEM|%s|%s|%s|%s|%s|%s|%s\n' "$f" "$t" "$l_mode" "$own" "$pkg" "$v" "$(sha256sum "$f" | awk '{print $1}')"
   n=$((n+1))
done < <(printf '%s\n' "${a_files[@]}" | sort -u)
printf 'END|%s\n' "$n"
