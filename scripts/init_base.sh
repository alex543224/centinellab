#!/usr/bin/env bash
set -euo pipefail

# Uso: sudo ./init_base.sh <hostname_corto> <ip_cidr> <gateway> [standard|victim]
NEW_HOST="${1:?Falta hostname corto (ej: pan01)}"
IP_CIDR="${2:?Falta IP/CIDR (ej: 10.20.20.20/24)}"
GW="${3:?Falta gateway (ej: 10.20.20.1)}"
ROLE_MODE="${4:-standard}"
SSH_KEYS_DIR="${SSH_KEYS_DIR:-/tmp/centinel_ssh_keys}"
FQDN="${NEW_HOST}.centinellab.local"

if [ "$(id -u)" -ne 0 ]; then
  echo "ERROR: ejecutar como root o con sudo." >&2
  exit 1
fi

# 1. Hostname FQDN y /etc/hosts coherente
hostnamectl set-hostname "${FQDN}"
cat <<EOF > /etc/hosts
127.0.0.1       localhost
127.0.1.1       ${FQDN} ${NEW_HOST}
10.20.20.1      fw01.centinellab.local fw01
10.20.20.10     vic01.centinellab.local vic01 web.centinellab.local
10.20.20.20     pan01.centinellab.local pan01 soc.centinellab.local
10.10.10.50     atk01.centinellab.local atk01
EOF

# 2. Detectar NIC principal (excluyendo lo)
IFACE=$(ip -o link show | awk -F': ' '$2 != "lo" {print $2; exit}')
IFACE="${IFACE%%@*}"
if [ -z "${IFACE}" ]; then
  echo "ERROR: no se detecto interfaz de red." >&2
  exit 1
fi
echo "[init_base] Interfaz detectada: ${IFACE} -> ${IP_CIDR} via ${GW}"

# 3. Configurar /etc/network/interfaces estatico
cat <<EOF > /etc/network/interfaces
# Generado por CentinelLab init_base.sh
source /etc/network/interfaces.d/*

auto lo
iface lo inet loopback

auto ${IFACE}
iface ${IFACE} inet static
    address ${IP_CIDR}
    gateway ${GW}
    dns-nameservers 10.20.20.1
    dns-search centinellab.local
EOF

# Desactivar dhcpcd si esta activo y aplicar IP estatica sin cortar SSH
if systemctl list-unit-files | grep -q '^dhcpcd\.service'; then
  systemctl disable --now dhcpcd || true
fi
pkill -x dhcpcd || true
ip addr replace "${IP_CIDR}" dev "${IFACE}"
ip link set "${IFACE}" up
ip route replace default via "${GW}" dev "${IFACE}"
# Eliminar direcciones APIPA 169.254.x.x residuales
while read -r cidr; do
  [ -n "${cidr}" ] && ip addr del "${cidr}" dev "${IFACE}" || true
done < <(ip -4 -o addr show dev "${IFACE}" | awk '$4 ~ /^169\.254\./ {print $4}')

cat <<EOF > /etc/resolv.conf
search centinellab.local
nameserver 10.20.20.1
EOF

# 4. Cuentas nominales del equipo con clave publica Ed25519 y auditoria sudo
for usr in rperez anavarro jrubino; do
  if ! id -u "${usr}" >/dev/null 2>&1; then
    useradd -m -s /bin/bash -G sudo "${usr}"
  else
    usermod -aG sudo "${usr}"
  fi
  install -d -m 700 -o "${usr}" -g "${usr}" "/home/${usr}/.ssh"
  if [ -f "${SSH_KEYS_DIR}/${usr}.pub" ]; then
    install -m 600 -o "${usr}" -g "${usr}" "${SSH_KEYS_DIR}/${usr}.pub" "/home/${usr}/.ssh/authorized_keys"
  elif [ -f "${SSH_KEYS_DIR}/id_ed25519_centinel.pub" ]; then
    install -m 600 -o "${usr}" -g "${usr}" "${SSH_KEYS_DIR}/id_ed25519_centinel.pub" "/home/${usr}/.ssh/authorized_keys"
  fi
done

# Mantener alex con sudo NOPASSWD para automatizacion y habilitar log de sudo
cat <<'EOF' > /etc/sudoers.d/90-centinel-audit
Defaults logfile="/var/log/sudo.log"
Defaults log_input, log_output
%sudo ALL=(ALL:ALL) NOPASSWD:ALL
EOF
chmod 440 /etc/sudoers.d/90-centinel-audit
touch /var/log/sudo.log && chmod 600 /var/log/sudo.log

# 5. Endurecimiento SSH
cat <<'EOF' > /etc/ssh/sshd_config.d/99-centinellab.conf
PermitRootLogin no
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
MaxAuthTries 4
LogLevel VERBOSE
EOF

if [ "${ROLE_MODE}" = "victim" ]; then
  if ! id -u soporte_pyme >/dev/null 2>&1; then
    useradd -m -s /bin/bash soporte_pyme
  fi
  cat <<'EOF' >> /etc/ssh/sshd_config.d/99-centinellab.conf

# Cuenta controlada sin privilegios para pruebas de fuerza bruta SSH y fail2ban
Match User soporte_pyme
    PasswordAuthentication yes
    PubkeyAuthentication no
    AllowTcpForwarding no
EOF
fi

sshd -t
systemctl reload ssh || systemctl restart ssh
echo "[init_base] ${FQDN} configurado correctamente."
