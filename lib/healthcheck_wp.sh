#!/usr/bin/env bash
# Chay tren control. Dung: bash ${ROOT:-$HOME/cis}/lib/healthcheck_wp.sh <IP_web>
W="$1"
echo " Health check WordPress $(date '+%F %T') "
for p in "/" "/wp-login.php" "/?rest_route=/" "/?rest_route=/wp/v2/posts"; do
  printf '%-30s ' "$p"
  curl -s -o /dev/null -w "HTTP %{http_code}  %{time_total}s\n" "http://$W$p"
done
echo "Tieu de bai viet doc tu MariaDB (qua REST) "
curl -s "http://$W/?rest_route=/wp/v2/posts" | grep -o '"title":{"rendered":"[^"]*"' | head -5
