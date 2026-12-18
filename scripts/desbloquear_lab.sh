#!/usr/bin/env bash
set -euo pipefail
TARGET_IP="${1:-10.10.10.50}"
echo "[desbloquear_lab] Levantando posible baneo de ${TARGET_IP} en vic01..."
for jail in sshd nginx-http-auth; do
  sudo fail2ban-client set "${jail}" unbanip "${TARGET_IP}" >/dev/null 2>&1 || true
done
sudo fail2ban-client status sshd
sudo fail2ban-client status nginx-http-auth
