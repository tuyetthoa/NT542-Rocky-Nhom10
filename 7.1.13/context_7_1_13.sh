# Lien he dich vu (chi doc)
echo "Tai khoan chay dich vu web (so tien trinh):"
ps -eo user:12,comm | grep -E 'nginx|php-fpm' | sort | uniq -c
echo "So tep SUID/SGID trong /var/www /usr/share/nginx /tmp /var/tmp:"
find /var/www /usr/share/nginx /tmp /var/tmp -type f \( -perm -4000 -o -perm -2000 \) 2>/dev/null | wc -l
echo "So mount NFS dang dung:"
findmnt -rn -t nfs,nfs4 | wc -l
echo "So dong NFS trong /etc/fstab:"
grep -cE '^[^#].*[[:space:]]nfs4?[[:space:]]' /etc/fstab
echo "Goi phu thuoc nfs-utils:"
rpm -q --whatrequires nfs-utils 2>&1 | head -3
