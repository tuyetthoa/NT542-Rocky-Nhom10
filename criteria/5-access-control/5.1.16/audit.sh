
#!/bin/bash
# CIS 5.1.16 - Ensure sshd MaxAuthTries is configured

source "${ROOT:-$HOME/cis}/lib/kq.sh"

HOSTS=("web" "db")
EXPECTED=4
OVERALL="PASS"

for HOST in "${HOSTS[@]}"; do
    HOST_STATUS="PASS"
    NOTE=""

    CONFIG=$(ssh "$HOST" 'sudo -n sshd -t && sudo -n sshd -T' 2>/dev/null)
    SSH_STATUS=$?

    if [ "$SSH_STATUS" -ne 0 ] || [ -z "$CONFIG" ]; then
        HOST_STATUS="ERROR"
        NOTE="Cannot retrieve or validate SSH configuration"
    else
        VALUE=$(echo "$CONFIG" |
            awk 'tolower($1)=="maxauthtries" {print $2}')

        if ! [[ "$VALUE" =~ ^[0-9]+$ ]]; then
            HOST_STATUS="ERROR"
            NOTE="MaxAuthTries is missing or invalid"
        elif [ "$VALUE" -le "$EXPECTED" ]; then
            HOST_STATUS="PASS"
            NOTE="MaxAuthTries: $VALUE (limit: $EXPECTED)"
        else
            HOST_STATUS="FAIL"
            NOTE="MaxAuthTries: $VALUE exceeds limit $EXPECTED"
        fi
    fi

    kq "5.1.16" "$HOST" "$HOST_STATUS" "$NOTE"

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
