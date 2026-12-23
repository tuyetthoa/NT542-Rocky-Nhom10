#!/usr/bin/env bash
# ./infra_check.sh truoc | sau
WEB=172.31.26.179; DB=172.31.25.237; KEY="$HOME/labsuser.pem"
out="$HOME/cis/results/infra_$1.txt"; mkdir -p "$(dirname "$out")"
r() { ssh -i "$KEY" -o ConnectTimeout=8 rocky@"$1" "sudo bash -s"; }
{
for m in web db; do
  ip=$([ $m = web ] && echo $WEB || echo $DB)
  echo "$m "
  r $ip <<'REMOTE'
echo "-- dich vu"
for s in sshd firewalld rsyslog auditd chronyd nginx php-fpm mariadb; do
  systemctl cat $s.service &>/dev/null && printf '%s=%s\n' $s "$(systemctl is-active $s)"
done
echo "-- unit loi"; systemctl --failed --no-legend | awk '{print $2}'
echo "-- cong dang nghe"; ss -tlnH | awk '{print $4}' | sort
echo "-- selinux"; getenforce
echo "-- firewall"; firewall-cmd --list-services
REMOTE
done
echo " website "
for u in / /wp-login.php '/?rest_route=/wp/v2/posts&per_page=1' /wp-admin/; do
  printf '%s %s\n' "$u" "$(curl -s -o /dev/null --max-time 10 -w '%{http_code}' "http://$WEB$u")"
done
} > "$out" 2>&1
echo "Da luu $out"
