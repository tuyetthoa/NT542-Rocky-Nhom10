# Health check WordPress (chi doc)
for u in / /wp-login.php /?rest_route=/ ; do
  printf '%-14s HTTP %s\n' "$u" "$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1$u")"
done
echo "tieu de trang: $(curl -sL http://127.0.0.1/ | grep -o '<title>[^<]*' | head -1)"
echo "dich vu: nginx=$(systemctl is-active nginx) php-fpm=$(systemctl is-active php-fpm)"
