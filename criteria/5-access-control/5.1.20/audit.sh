
#!/bin/bash
# CIS 5.1.20 - Audit PermitRootLogin

source "${ROOT:-$HOME/cis}/lib/kq.sh"

HOSTS=("web" "db")
OVERALL="PASS"

for HOST in "${HOSTS[@]}"; do
    VALUE=$(ssh "$HOST" 'sudo -n sshd -t && sudo -n sshd -T' 2>/dev/null |
        awk 'tolower($1)=="permitrootlogin" {print tolower($2)}')
    STATUS=$?

    if [ "$STATUS" -ne 0 ] || [ -z "$VALUE" ]; then
        RESULT="ERROR"
        NOTE="Cannot check PermitRootLogin"
    elif [ "$VALUE" = "no" ]; then
        RESULT="PASS"
        NOTE="PermitRootLogin: no"
    else
        RESULT="FAIL"
        NOTE="PermitRootLogin: $VALUE"
    fi

    kq "5.1.20" "$HOST" "$RESULT" "$NOTE"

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
