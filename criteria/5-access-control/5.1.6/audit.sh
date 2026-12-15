
#!/bin/bash
# CIS 5.1.6 - Ensure sshd Ciphers are configured

source "${ROOT:-$HOME/cis}/lib/kq.sh"

HOSTS=("web" "db")
OVERALL="PASS"

WEAK_CIPHERS="3des-cbc|aes128-cbc|aes192-cbc|aes256-cbc"

for HOST in "${HOSTS[@]}"; do
    HOST_STATUS="PASS"
    NOTE=""

    CONFIG=$(ssh "$HOST" "sudo -n sshd -T 2>/dev/null")
    SSH_STATUS=$?

    if [ "$SSH_STATUS" -ne 0 ] || [ -z "$CONFIG" ]; then
        HOST_STATUS="ERROR"
        NOTE="Cannot retrieve effective SSH configuration"
    else
        CIPHERS=$(echo "$CONFIG" |
            awk 'tolower($1) == "ciphers" {$1=""; sub(/^[[:space:]]+/, ""); print}')

        if [ -z "$CIPHERS" ]; then
            HOST_STATUS="ERROR"
            NOTE="Cannot retrieve effective cipher list"
        elif echo "$CIPHERS" | grep -Eiq "(^|,)($WEAK_CIPHERS)(,|$)"; then
            HOST_STATUS="FAIL"
            NOTE="Weak CBC cipher detected"
        else
            NOTE="No weak CBC ciphers detected"
        fi
    fi

    kq "5.1.6" "$HOST" "$HOST_STATUS" "$NOTE"

    if [ "$HOST_STATUS" = "ERROR" ]; then
        OVERALL="ERROR"
    elif [ "$HOST_STATUS" = "FAIL" ] && [ "$OVERALL" = "PASS" ]; then
        OVERALL="FAIL"
    fi
done

if [ "$OVERALL" = "ERROR" ]; then
    exit 2
elif [ "$OVERALL" = "FAIL" ]; then
    exit 1
else
    exit 0
fi

