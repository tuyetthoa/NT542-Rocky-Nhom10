
#!/bin/bash

# CIS 5.1.6 - Remediate weak SSH ciphers

HOSTS=("web" "db")
MODULE="CISSSHWEAKCIPHERS"
WEAK='(3des-cbc|aes128-cbc|aes192-cbc|aes256-cbc)'
OVERALL="PASS"

for HOST in "${HOSTS[@]}"; do
    echo
    echo "[$HOST]"

    ssh "$HOST" 'bash -s' <<'REMOTE'
MODULE="CISSSHWEAKCIPHERS"
FILE="/etc/crypto-policies/policies/modules/${MODULE}.pmod"
WEAK='(3des-cbc|aes128-cbc|aes192-cbc|aes256-cbc)'

# Check current ciphers
CIPHERS=$(sudo -n sshd -T 2>/dev/null |
    awk 'tolower($1)=="ciphers" {$1=""; sub(/^[[:space:]]+/, ""); print}')

if [ -z "$CIPHERS" ]; then
    echo "[ERROR] Cannot retrieve SSH ciphers"
    exit 2
fi

if ! echo "$CIPHERS" | grep -Eiq "$WEAK"; then
    echo "[INFO] No remediation required"
    echo "[PASS] No weak CBC ciphers detected"
    exit 0
fi

# Read current policy
POLICY=$(sudo -n update-crypto-policies --show) || exit 2

# Avoid overwriting an existing module
if sudo -n test -e "$FILE"; then
    echo "[ERROR] Crypto-policy module already exists"
    exit 2
fi

# Backup current policy
BACKUP="/var/backups/cis-5.1.6-$(date +%Y%m%d-%H%M%S)"
sudo -n mkdir -p "$BACKUP" || exit 2
echo "$POLICY" | sudo -n tee "$BACKUP/policy.txt" >/dev/null || exit 2

# Create CIS module
printf '%s\n' \
    "# CIS 5.1.6" \
    "cipher@SSH = -3DES-CBC -AES-128-CBC -AES-192-CBC -AES-256-CBC" |
    sudo -n tee "$FILE" >/dev/null || exit 2

# Apply policy
if ! sudo -n update-crypto-policies --set "${POLICY}:${MODULE}"; then
    sudo -n rm -f "$FILE"
    exit 2
fi

# Validate and reload SSH
if ! sudo -n sshd -t ||
   ! sudo -n systemctl reload-or-restart sshd; then
    sudo -n update-crypto-policies --set "$POLICY"
    sudo -n rm -f "$FILE"
    sudo -n systemctl reload-or-restart sshd
    echo "[ERROR] Remediation failed; previous policy restored"
    exit 2
fi

# Verify again
CIPHERS=$(sudo -n sshd -T 2>/dev/null |
    awk 'tolower($1)=="ciphers" {$1=""; sub(/^[[:space:]]+/, ""); print}')

if [ -z "$CIPHERS" ] || echo "$CIPHERS" | grep -Eiq "$WEAK"; then
    sudo -n update-crypto-policies --set "$POLICY"
    sudo -n rm -f "$FILE"
    sudo -n systemctl reload-or-restart sshd
    echo "[ERROR] Verification failed; rollback attempted"
    exit 2
fi

echo "[PASS] Weak CBC ciphers disabled"
exit 0
REMOTE

    STATUS=$?

    if [ "$STATUS" -eq 0 ]; then
        HOST_STATUS="PASS"
    elif [ "$STATUS" -eq 2 ]; then
        HOST_STATUS="ERROR"
    else
        HOST_STATUS="FAIL"
    fi

    echo "[RESULT] $HOST_STATUS"
    echo "[SUMMARY] $HOST: $HOST_STATUS"

    if [ "$HOST_STATUS" = "ERROR" ]; then
        OVERALL="ERROR"
    elif [ "$HOST_STATUS" = "FAIL" ] && [ "$OVERALL" = "PASS" ]; then
        OVERALL="FAIL"
    fi
done

echo
echo "[SUMMARY] CIS 5.1.6 remediation: $OVERALL"

if [ "$OVERALL" = "ERROR" ]; then
    exit 2
elif [ "$OVERALL" = "FAIL" ]; then
    exit 1
else
    exit 0
fi
