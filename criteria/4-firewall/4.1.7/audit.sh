
#!/bin/bash

# CIS 4.1.7 - Ensure firewalld services and ports are configured
# MANUAL - Audit only

source "${ROOT:-$HOME/cis}/lib/kq.sh"

HOSTS=("web" "db")
OVERALL="PASS"

for HOST in "${HOSTS[@]}"; do

    OUTPUT=$(ssh -o BatchMode=yes -o ConnectTimeout=10 "$HOST" "bash -s -- $HOST" <<'REMOTE'
ROLE="$1"
FAIL=0

check() {
    if [[ "$2" == "true" ]]; then
        echo "[PASS] $1"
    else
        echo "[FAIL] $1"
        FAIL=$((FAIL + 1))
    fi
}

# Check firewalld service
STATE=$(sudo -n systemctl is-active firewalld 2>/dev/null)
check "firewalld is active" "$([[ "$STATE" == "active" ]] && echo true || echo false)"

if [[ "$STATE" != "active" ]]; then
    echo "AUDIT_RESULT|FAIL|firewalld is not active"
    exit 1
fi

# Check active zone and interface
ZONE=$(sudo -n firewall-cmd --get-zone-of-interface=ens5 2>/dev/null)
check "Active zone is public" "$([[ "$ZONE" == "public" ]] && echo true || echo false)"

ACTIVE_ZONES=$(sudo -n firewall-cmd --get-active-zones 2>/dev/null)
check "Interface ens5 is active" \
    "$(grep -qE '^[[:space:]]*interfaces:.*(^|[[:space:]])ens5([[:space:]]|$)' <<< "$ACTIVE_ZONES" && echo true || echo false)"

# Expected services for each server
if [[ "$ROLE" == "web" ]]; then
    EXPECTED="cockpit dhcpv6-client http ssh"
else
    EXPECTED="cockpit dhcpv6-client ssh"
fi

normalize() {
    tr ' ' '\n' <<< "$1" | sed '/^$/d' | sort | paste -sd ' ' -
}

# Check runtime and permanent services
RUNTIME_SERVICES=$(sudo -n firewall-cmd --zone=public --list-services 2>/dev/null)
PERMANENT_SERVICES=$(sudo -n firewall-cmd --permanent --zone=public --list-services 2>/dev/null)

check "Runtime services match expected policy" \
    "$([[ "$(normalize "$RUNTIME_SERVICES")" == "$(normalize "$EXPECTED")" ]] && echo true || echo false)"

check "Permanent services match expected policy" \
    "$([[ "$(normalize "$PERMANENT_SERVICES")" == "$(normalize "$EXPECTED")" ]] && echo true || echo false)"

# Check directly opened ports
RUNTIME_PORTS=$(sudo -n firewall-cmd --zone=public --list-ports 2>/dev/null)
PERMANENT_PORTS=$(sudo -n firewall-cmd --permanent --zone=public --list-ports 2>/dev/null)

check "No unexpected runtime ports" "$([[ -z "$RUNTIME_PORTS" ]] && echo true || echo false)"
check "No unexpected permanent ports" "$([[ -z "$PERMANENT_PORTS" ]] && echo true || echo false)"

# Check MariaDB access rule on DB
if [[ "$ROLE" == "db" ]]; then
    RULE='rule family="ipv4" source address="172.31.26.179" port port="3306" protocol="tcp" accept'

    RUNTIME_RULES=$(sudo -n firewall-cmd --zone=public --list-rich-rules 2>/dev/null)
    PERMANENT_RULES=$(sudo -n firewall-cmd --permanent --zone=public --list-rich-rules 2>/dev/null)

    check "Runtime MariaDB rule allows WEB" \
        "$(grep -Fxq "$RULE" <<< "$RUNTIME_RULES" && echo true || echo false)"

    check "Permanent MariaDB rule allows WEB" \
        "$(grep -Fxq "$RULE" <<< "$PERMANENT_RULES" && echo true || echo false)"
fi

if (( FAIL == 0 )); then
    echo "AUDIT_RESULT|PASS|Firewall policy checks passed"
    exit 0
else
    echo "AUDIT_RESULT|FAIL|Firewall policy checks failed: $FAIL checks"
    exit 1
fi
REMOTE
)

    RESULT_LINE=$(grep '^AUDIT_RESULT|' <<< "$OUTPUT" | tail -n 1)

    if [ -z "$RESULT_LINE" ]; then
        RESULT="ERROR"
        NOTE="Cannot retrieve firewall audit result"
    else
        IFS='|' read -r _ RESULT NOTE <<< "$RESULT_LINE"
    fi

    kq "4.1.7" "$HOST" "$RESULT" "$NOTE"

    if [ "$RESULT" = "ERROR" ]; then
        OVERALL="ERROR"
    elif [ "$RESULT" = "FAIL" ] && [ "$OVERALL" = "PASS" ]; then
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
