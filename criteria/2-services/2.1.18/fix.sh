#!/usr/bin/env bash
# CIS 2.1.18 - go hoac vo hieu web server. Cach dung: ./fix.sh web|db [-y]
# Tu choi tren may trong APPROVED_WEB (mac dinh: web) vi go web server se lam ngung website cong ty ABC.
# Goi khong ai can: disable --now roi go goi. Co goi phu thuoc: disable --now roi mask.

ID="2.1.18"
APPROVED_WEB="${APPROVED_WEB:-web}"
h="$1"
[ -z "$h" ] && { echo "Cach dung: $0 web|db [-y]"; exit 1; }
if [[ " $APPROVED_WEB " == *" $h "* ]]; then
  echo "Bo qua $ID tren may $h: web server la chuc nang chinh duoc phe duyet (khac phuc se lam ngung website)."
  exit 0
fi
if [ "$2" != "-y" ]; then
  read -rp "Khac phuc $ID tren may $h (tat va go httpd/nginx)? [y/N] " a
  [[ "$a" =~ ^[yY]$ ]] || { echo "Bo qua."; exit 0; }
fi

ssh -o BatchMode=yes "$h" 'bash -s' <<'EOF'
set -e
done_any=0
for p in httpd nginx; do
  rpm -q "$p" >/dev/null 2>&1 || continue
  done_any=1
  if [ "$p" = httpd ]; then units="httpd.socket httpd.service"; else units="nginx.service"; fi
  req=$(rpm -q --whatrequires "$p" 2>/dev/null | grep -v '^no package requires' || true)
  sudo systemctl disable --now $units 2>/dev/null || true
  if [ -z "$req" ]; then
    sudo dnf remove -y "$p"; echo "Da go $p"
  else
    sudo systemctl mask $units; echo "Giu $p vi phu thuoc ($req); da disable va mask"
  fi
done
[ "$done_any" = 0 ] && echo "Khong co web server, khong can khac phuc."
echo "Xong 2.1.18"
EOF
