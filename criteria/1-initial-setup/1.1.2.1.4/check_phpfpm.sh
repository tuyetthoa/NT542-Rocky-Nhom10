#!/usr/bin/env bash
# Kiem chung /tmp ben trong khong gian mount cua php-fpm (tao 2 tep tam roi xoa)
P=$(systemctl show -p MainPID --value php-fpm)
U=$(awk -F= '/^user *=/{gsub(/ /,"",$2);print $2}' /etc/php-fpm.d/www.conf)
systemctl show php-fpm -p PrivateTmp
echo "User cua php-fpm: $U"
nsenter -t "$P" -m findmnt -nT /tmp
nsenter -t "$P" -m sudo -u "$U" bash -c 'echo ghi_duoc > /tmp/cis_test && cat /tmp/cis_test; cp /bin/true /tmp/cis_bin; /tmp/cis_bin; echo "exec_exit=$?"; rm -f /tmp/cis_test /tmp/cis_bin'
echo "--- journal php-fpm (10 phut) ---"; journalctl -u php-fpm --since '10 min ago' --no-pager | tail -5
echo "--- nginx error.log ---"; tail -5 /var/log/nginx/error.log
