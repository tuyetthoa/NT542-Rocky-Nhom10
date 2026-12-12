
#!/bin/bash
# CIS 5.1.19 - Remediate PermitEmptyPasswords

HOSTS=("web" "db")
OVERALL="PASS"

for HOST in "${HOSTS[@]}"; do
    echo
    echo "[$HOST]"

    ssh "$HOST" 'sudo -n bash -s' <<'REMOTE'
CONFIG="/etc/ssh/sshd_config"
CURRENT=$(sshd -T | awk '$1=="permitemptypasswords" {print $2}')

echo "[INFO] Current PermitEmptyPasswords: $CURRENT"

if [ "$CURRENT" = "no" ]; then
    echo "[INFO] No remediation required"
    exit 0
fi

cp -a "$CONFIG" "${CONFIG}.cis-5.1.19.bak" || exit 2

sed -i '/^[[:space:]]*PermitEmptyPasswords[[:space:]]/d' "$CONFIG"
sed -i '/^[[:space:]]*Include[[:space:]]/i PermitEmptyPasswords no' "$CONFIG"

if ! sshd -t; then
    cp -a "${CONFIG}.cis-5.1.19.bak" "$CONFIG"
    echo "[ERROR] Invalid SSH configuration; backup restored"
    exit 2
fi

systemctl reload-or-restart sshd || exit 2

CURRENT=$(sshd -T | awk '$1=="permitemptypasswords" {print $2}')

if [ "$CURRENT" = "no" ]; then
    echo "[PASS] PermitEmptyPasswords is no"
    exit 0
else
    echo "[FAIL] PermitEmptyPasswords is $CURRENT"
    exit 1
fi
REMOTE

    STATUS=$?

    if [ "$STATUS" -eq 0 ]; then
        RESULT="PASS"
    else
        RESULT="ERROR"
        OVERALL="ERROR"
    fi

    echo "[RESULT] $RESULT"
    echo "[SUMMARY] $HOST: $RESULT"
done

echo
echo "[SUMMARY] CIS 5.1.19 remediation: $OVERALL"

[ "$OVERALL" = "PASS" ] && exit 0 || exit 2
