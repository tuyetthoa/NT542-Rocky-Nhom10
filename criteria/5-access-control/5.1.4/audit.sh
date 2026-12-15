
#!/bin/bash
# CIS 5.1.4 - Ensure sshd access is configured

source "${ROOT:-$HOME/cis}/lib/kq.sh"

HOSTS=("web" "db")
EXPECTED="rocky"
OVERALL="PASS"

for HOST in "${HOSTS[@]}"; do
    HOST_STATUS="PASS"
    NOTE=""

    CONFIG=$(ssh "$HOST" "sudo -n sshd -T 2>/dev/null")

    if [ $? -ne 0 ] || [ -z "$CONFIG" ]; then
        HOST_STATUS="ERROR"
        NOTE="Cannot retrieve effective SSH configuration"
    else
        ALLOW_USERS=$(echo "$CONFIG" |
            awk '$1 == "allowusers" {print $2}')

        if [ "$ALLOW_USERS" != "$EXPECTED" ]; then
            HOST_STATUS="FAIL"
            NOTE="Expected AllowUsers $EXPECTED, got: ${ALLOW_USERS:-not configured}"
        fi

        POSITION=$(ssh "$HOST" "sudo -n awk '
            /^[[:space:]]*AllowUsers[[:space:]]+/ {a=NR}
            /^[[:space:]]*Include[[:space:]]/ {i=NR}
            END {
                if (a>0 && (i==0 || a<i)) print \"PASS\"
                else print \"FAIL\"
            }
        ' /etc/ssh/sshd_config" 2>/dev/null)

        if [ "$POSITION" != "PASS" ]; then
            HOST_STATUS="FAIL"
            NOTE="${NOTE:+$NOTE; }AllowUsers missing or placed after Include"
        fi

        if [ "$HOST_STATUS" = "PASS" ]; then
            NOTE="AllowUsers rocky is configured before Include"
        fi
    fi

    kq "5.1.4" "$HOST" "$HOST_STATUS" "$NOTE"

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
