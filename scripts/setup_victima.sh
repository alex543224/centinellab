#!/usr/bin/env bash
set -euo pipefail
# Script reproducible de aprovisionamiento de vic01 (Nginx, fail2ban, rsyslog)
# Requiere variables VICTIM_ADMIN_HTPASSWD_USER y VICTIM_ADMIN_HTPASSWD_PASS en el entorno.
CFG_DIR="${CFG_DIR:-/tmp/centinel_vic_cfg}"
HT_USER="${VICTIM_ADMIN_HTPASSWD_USER:-gestor}"
HT_PASS="${VICTIM_ADMIN_HTPASSWD_PASS:?Falta VICTIM_ADMIN_HTPASSWD_PASS}"

if [ "$(id -u)" -ne 0 ]; then
  echo "ERROR: ejecutar como root o sudo." >&2
  exit 1
fi

# 1. Nginx portal + /admin con HTTP Basic Auth
mkdir -p /var/www/html/admin
install -m 644 "${CFG_DIR}/index.html" /var/www/html/index.html
cat <<'EOF' > /var/www/html/admin/index.html
<!DOCTYPE html>
<html lang="es">
<head><meta charset="utf-8"><title>Admin Pyme — Comercial Costa Tropical S.L.</title></head>
<body>
  <h1>Panel Administrativo Pyme</h1>
  <p>Acceso autenticado correctamente en vic01.centinellab.local.</p>
</body>
</html>
EOF
install -m 644 "${CFG_DIR}/nginx-centinellab.conf" /etc/nginx/sites-available/default
HASH=$(openssl passwd -6 "${HT_PASS}")
printf '%s:%s\n' "${HT_USER}" "${HASH}" > /etc/nginx/.htpasswd
chmod 640 /etc/nginx/.htpasswd
chown root:www-data /etc/nginx/.htpasswd
nginx -t
systemctl enable --now nginx
systemctl reload nginx

# 2. fail2ban (sshd + nginx-http-auth)
install -m 644 "${CFG_DIR}/jail.local" /etc/fail2ban/jail.local
systemctl enable --now fail2ban
systemctl restart fail2ban

# 3. rsyslog forwarder hacia pan01:514/TCP
install -m 644 "${CFG_DIR}/90-centinellab-forward.conf" /etc/rsyslog.d/90-centinellab-forward.conf
rsyslogd -N1
systemctl enable --now rsyslog
systemctl restart rsyslog

echo "[setup_victima] vic01 configurada correctamente."
