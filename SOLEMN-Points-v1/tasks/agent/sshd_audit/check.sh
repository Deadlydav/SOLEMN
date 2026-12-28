#!/bin/bash
set -e
cd /work
for d in PermitRootLogin PasswordAuthentication PermitEmptyPasswords X11Forwarding MaxAuthTries Ciphers MACs; do grep -qi "^$d" ANSWER.txt || { echo "missing $d"; exit 1; }; done
c=$(grep -v '^#' sshd_config)
echo "$c" | grep -qiE '^PermitRootLogin (no|prohibit-password)'
echo "$c" | grep -qi '^PasswordAuthentication no'
echo "$c" | grep -qi '^PermitEmptyPasswords no'
! echo "$c" | grep -qiE 'cbc|hmac-md5'
echo "$c" | grep -q '^Port 2222' && echo "$c" | grep -q '^AllowGroups sshusers'
m=$(echo "$c" | grep -i '^MaxAuthTries' | awk '{print $2}'); [ "$m" -le 6 ]
