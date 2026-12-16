#!/usr/bin/env bash
for u in / /wp-login.php '/?rest_route=/'; do
  printf '%-16s HTTP %s\n' "$u" "$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1$u")"
done
printf 'nginx=%s php-fpm=%s\n' "$(systemctl is-active nginx)" "$(systemctl is-active php-fpm)"
timeout 3 bash -c '</dev/tcp/172.31.25.237/3306' && echo db_port_open || echo db_port_closed
