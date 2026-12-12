#!/bin/bash

# CIS 5.1.16 - Remediate MaxAuthTries

HOSTS=("web" "db")
OVERALL="PASS"

for HOST in "${HOSTS[@]}"; do
    echo
    echo "[$HOST]"

    ssh "$HOST" 'sudo -n bash -s' <<'REMOTE'
CONFIG="/etc/ssh/sshd_config"
CURRENT=$(sshd -T | awk '$1=="maxauthtries" {print $2}')

echo "[INFO] Current MaxAuthTries: $CURRENT"

if [ "$CURRENT" -le 4 ]; then
    echo "[INFO] No remediation required"
    exit 0
fi

# Backup configuration
cp -a "$CONFIG" "${CONFIG}.cis-5.1.16.bak" || exit 2

# Configure MaxAuthTries
sed -i '/^[[:space:]]*MaxAuthTries[[:space:]]/d' "$CONFIG"
sed -i '/^[[:space:]]*Include[[:space:]]/i MaxAuthTries 4' "$CONFIG"

# Validate and reload
if ! sshd -t; then
    cp -a "${CONFIG}.cis-5.1.16.bak" "$CONFIG"
    echo "[ERROR] Invalid SSH configuration; backup restored"
    exit 2
fi

systemctl reload sshd || exit 2

# Verify
CURRENT=$(sshd -T | awk '$1=="maxauthtries" {print $2}')

if [ "$CURRENT" -le 4 ]; then
    echo "[PASS] MaxAuthTries is $CURRENT"
    exit 0
else
    echo "[FAIL] MaxAuthTries is $CURRENT"
    exit 1
fi
REMOTE

    STATUS=$?

    if [ "$STATUS" -eq 0 ]; then
        HOST_STATUS="PASS"
    else
        HOST_STATUS="ERROR"
    fi

    echo "[RESULT] $HOST_STATUS"
    echo "[SUMMARY] $HOST: $HOST_STATUS"

    if [ "$HOST_STATUS" = "ERROR" ]; then
        OVERALL="ERROR"
    fi
done

echo
echo "[SUMMARY] CIS 5.1.16 remediation: $OVERALL"

[ "$OVERALL" = "PASS" ] && exit 0 || exit 2
