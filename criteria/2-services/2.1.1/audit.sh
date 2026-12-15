#!/usr/bin/env bash
# CIS Rocky Linux 10 - 2.1.1 Ensure autofs services are not in use (Level 1 Server, Automated)
# Nguoi phu trach: Dao Duc Thinh (nhom B)
# Chay tren may control, SSH sang may dich, chi doc. Moi may in mot dong KQ|ID|may|ket qua|ghi chu.
#   - goi autofs chua cai                                              -> PASS
#   - da cai, co goi khac phu thuoc, dich vu tat va khong con lien ket -> PASS co dieu kien
#   - da cai ma khong goi nao can, hoac dich vu con bat/chay/lien ket  -> FAIL

ID="2.1.1"
source ${ROOT:-$HOME/cis}/lib/kq.sh
HOSTS="${HOSTS:-web db}"

REMOTE=$(cat <<'EOF'
if ! rpm -q autofs >/dev/null 2>&1; then
  echo "PASS|autofs khong duoc cai"; exit 0
fi
req=$(rpm -q --whatrequires autofs 2>/dev/null | grep -v '^no package requires' | paste -sd, -)
en=$(systemctl is-enabled autofs.service 2>/dev/null)
ac=$(systemctl is-active autofs.service 2>/dev/null)
link=$(ls /etc/systemd/system/*.wants/autofs.service 2>/dev/null)
st="is-enabled=${en:-?}, is-active=${ac:-?}${link:+, con lien ket khoi dong}"
if [ -n "$req" ] && [[ "$en" != enabled* ]] && [ "$ac" != "active" ] && [ -z "$link" ]; then
  echo "PASS_DK|da cai vi $req can, $st"
elif [ -z "$req" ]; then
  echo "FAIL|da cai ma khong goi nao can; $st"
else
  echo "FAIL|$st"
fi
EOF
)

for h in $HOSTS; do
  out=$(ssh -o BatchMode=yes -o ConnectTimeout=8 "$h" 'bash -s' <<<"$REMOTE" 2>/dev/null | tail -1)
  [ -z "$out" ] && { kq "$ID" "$h" ERROR "khong ket noi duoc may $h"; continue; }
  kq "$ID" "$h" "${out%%|*}" "${out#*|}"
done
