
#!/bin/bash
# CIS 5.1.19 - Audit PermitEmptyPasswords

source "${ROOT:-$HOME/cis}/lib/kq.sh"

HOSTS=("web" "db")
OVERALL="PASS"

for HOST in "${HOSTS[@]}"; do

    VALUE=$(ssh "$HOST" 'sudo -n sshd -t && sudo -n sshd -T' 2>/dev/null |
        awk 'tolower($1)=="permitemptypasswords" {print tolower($2)}')
    STATUS=$?

    if [ "$STATUS" -ne 0 ] || [ -z "$VALUE" ]; then
        RESULT="ERROR"
        NOTE="Cannot check PermitEmptyPasswords"
    elif [ "$VALUE" = "no" ]; then
        RESULT="PASS"
        NOTE="PermitEmptyPasswords: no"
    else
        RESULT="FAIL"
        NOTE="PermitEmptyPasswords: $VALUE"
    fi

    kq "5.1.19" "$HOST" "$RESULT" "$NOTE"

    if [ "$RESULT" = "ERROR" ]; then
        OVERALL="ERROR"
    elif [ "$RESULT" = "FAIL" ] && [ "$OVERALL" = "PASS" ]; then
        OVERALL="FAIL"
    fi
done

case "$OVERALL" in
    PASS) exit 0 ;;
    FAIL) exit 1 ;;
    ERROR) exit 2 ;;
esac

