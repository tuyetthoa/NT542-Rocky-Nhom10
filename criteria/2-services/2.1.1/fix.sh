#!/usr/bin/env bash
# CIS 2.1.1 - go hoac vo hieu autofs. Cach dung: ./fix.sh web|db [-y]
# Khong goi nao can autofs: disable --now roi go goi autofs.
# Co goi phu thuoc: disable --now roi mask (disable truoc de xoa ca lien ket khoi dong).
# Rui ro: low. Chi go dung goi autofs, khong go hang loat goi phu thuoc.

ID="2.1.1"
h="$1"
[ -z "$h" ] && { echo "Cach dung: $0 web|db [-y]"; exit 1; }
if [ "$2" != "-y" ]; then
  read -rp "Khac phuc $ID tren may $h (tat va go autofs)? [y/N] " a
  [[ "$a" =~ ^[yY]$ ]] || { echo "Bo qua."; exit 0; }
fi

ssh -o BatchMode=yes "$h" 'bash -s' <<'EOF'
set -e
if ! rpm -q autofs >/dev/null 2>&1; then echo "autofs khong duoc cai, khong can khac phuc."; exit 0; fi
req=$(rpm -q --whatrequires autofs 2>/dev/null | grep -v '^no package requires' || true)
sudo systemctl disable --now autofs.service 2>/dev/null || true
if [ -z "$req" ]; then
  sudo dnf remove -y autofs
  echo "Xong 2.1.1 (da go autofs)"
else
  sudo systemctl mask autofs.service
  echo "Xong 2.1.1 (giu goi vi phu thuoc: $req; da disable va mask)"
fi
EOF
