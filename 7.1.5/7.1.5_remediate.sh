#!/usr/bin/env bash
# CIS 7.1.5 - khac phuc theo tai lieu, chi chay sau khi admin xac nhan
f=/etc/shadow
before=$(stat -Lc '%a %U:%G' "$f")
chown root:root "$f" && chmod 0000 "$f"
after=$(stat -Lc '%a %U:%G' "$f")
echo "7.1.5|$(hostname)|REMEDIATE|truoc=$before sau=$after"
[ "$after" = "0 root:root" ]
