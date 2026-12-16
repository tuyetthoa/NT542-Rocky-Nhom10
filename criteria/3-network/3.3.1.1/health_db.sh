#!/usr/bin/env bash
printf 'mariadb=%s\n' "$(systemctl is-active mariadb)"
timeout 3 bash -c '</dev/tcp/172.31.25.237/3306' && echo db_port_open || echo db_port_closed
