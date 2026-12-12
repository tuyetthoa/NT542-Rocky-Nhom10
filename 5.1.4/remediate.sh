#!/bin/bash

# CIS 5.1.4 - Remediate SSH access configuration

HOSTS=("web" "db")
EXPECTED="rocky"
OVERALL="PASS"

echo "CIS 5.1.4 - SSH access remediation"

for HOST in "${HOSTS[@]}"; do
    echo
    echo "[$HOST]"

    # Check current effective configuration
    CONFIG=$(ssh "$HOST" "sudo -n sshd -T 2>/dev/null")
    if [ $? -ne 0 ] || [ -z "$CONFIG" ]; then
        echo "[ERROR] Cannot retrieve SSH configuration"
        OVERALL="ERROR"
        continue
    fi

    ALLOW_USERS=$(echo "$CONFIG" | awk '$1 == "allowusers" {print $2}')

    if [ "$ALLOW_USERS" = "$EXPECTED" ]; then
        echo "[INFO] AllowUsers is already configured correctly"
        echo "[RESULT] NO CHANGE"
        continue
    fi

    # Backup and update SSH configuration
    ssh "$HOST" "sudo -n bash -s" <<'REMOTE'
set -e

CONFIG_FILE="/etc/ssh/sshd_config"
BACKUP_FILE="/etc/ssh/sshd_config.cis-514.bak"

cp -a "$CONFIG_FILE" "$BACKUP_FILE"

# Remove existing AllowUsers directives, then insert the approved account
sed -i '/^[[:space:]]*AllowUsers[[:space:]]/d' "$CONFIG_FILE"

awk '
BEGIN { inserted=0 }
/^[[:space:]]*(Include|Match)[[:space:]]/ && inserted==0 {
    print "AllowUsers rocky"
    inserted=1
}
{ print }
END {
    if (inserted==0) print "AllowUsers rocky"
}
' "$CONFIG_FILE" > "${CONFIG_FILE}.tmp"

cat "${CONFIG_FILE}.tmp" > "$CONFIG_FILE"
rm -f "${CONFIG_FILE}.tmp"

# Validate configuration
if ! sshd -t; then
    cp -a "$BACKUP_FILE" "$CONFIG_FILE"
    echo "[ERROR] Invalid SSH configuration. Backup restored."
    exit 1
fi

# Reload SSH service
if ! systemctl reload sshd; then
    cp -a "$BACKUP_FILE" "$CONFIG_FILE"
    systemctl reload sshd
    echo "[ERROR] SSH reload failed. Backup restored."
    exit 1
fi

echo "[PASS] SSH configuration updated and reloaded"
REMOTE

    if [ $? -ne 0 ]; then
        echo "[ERROR] Remediation failed on $HOST"
        OVERALL="ERROR"
        continue
    fi

    # Verify effective configuration
    CONFIG=$(ssh "$HOST" "sudo -n sshd -T 2>/dev/null")
    if [ $? -eq 0 ] && [ "$(echo "$CONFIG" | awk '$1 == "allowusers" {print $2}')" = "$EXPECTED" ]; then
        echo "[PASS] AllowUsers is configured as $EXPECTED"
        echo "[RESULT] PASS"
    else
        echo "[FAIL] Verification failed"
        OVERALL="FAIL"
    fi
done

echo
echo "[SUMMARY] CIS 5.1.4 remediation: $OVERALL"

if [ "$OVERALL" = "ERROR" ]; then
    exit 2
elif [ "$OVERALL" = "FAIL" ]; then
    exit 1
else
    exit 0
fi
