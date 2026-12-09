#!/usr/bin/env bash
# Health check WordPress, chi doc
CFG=/var/www/wordpress/wp-config.php
H="$(grep WP_HOME "$CFG" 2>/dev/null | grep -oE "https?://[^'\"]+" | head -1 | sed -E 's#https?://##; s#/.*##')"
H="${H:-127.0.0.1}"
c(){ curl -s -o /dev/null -w '%{http_code}' --max-time 10 -H "Host: $H" "http://127.0.0.1$1"; }
h1=$(c /); h2=$(c /wp-login.php); h3=$(c '/?rest_route=/')
db=$(curl -s --max-time 10 -H "Host: $H" http://127.0.0.1/ | grep -ci 'error establishing a database connection')
ng=$(systemctl is-active nginx); ph=$(systemctl is-active php-fpm)
printf '%-34s %s\n' "Trang chu (HTTP)" "$h1" "wp-login.php (HTTP)" "$h2" "REST API (HTTP)" "$h3" \
  "Loi ket noi CSDL (0=khong)" "$db" "nginx" "$ng" "php-fpm" "$ph"
ok=1
for x in "$h1" "$h2" "$h3"; do [[ "$x" =~ ^[23] ]] || ok=0; done
[ "$db" = 0 ] && [ "$ng" = active ] && [ "$ph" = active ] || ok=0
[ $ok = 1 ] && { echo "HEALTH=OK"; exit 0; }
echo "HEALTH=FAIL"; exit 1
