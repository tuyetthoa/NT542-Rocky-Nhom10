#!/usr/bin/env bash
# CIS 7.1.5 - Remediation 
chown root:root /etc/shadow
chmod 0000 /etc/shadow
echo "7.1.5|$(hostname)|REMEDIATE|da chay chown root:root va chmod 0000"