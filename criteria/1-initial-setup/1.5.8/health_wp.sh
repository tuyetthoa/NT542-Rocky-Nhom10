#!/usr/bin/env bash
W="${1:-172.31.26.179}"
for u in "/" "/wp-login.php" "/?rest_route=/wp/v2/posts&per_page=1" "/wp-admin/"; do
   printf '%-40s ' "$u"
   curl -s -o /dev/null --max-time 10 -w '%{http_code} %{time_total}s -> %{redirect_url}\n' "http://$W$u" || echo " curl loi"
done
