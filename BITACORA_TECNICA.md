# BITÁCORA TÉCNICA — CentinelLab

## Fase 0 — Auditoría Inicial, SSH Ed25519 y Estructura del Repositorio
- **Decisiones técnicas:**
  - Se generó un par de claves Ed25519 exclusivo del laboratorio (`~/.ssh/id_ed25519_centinel`) y se definieron alias en `~/.ssh/config` (`fw01`, `pan01`, `vic01`, `atk01`) para automatización sin contraseñas interactivas.
  - Se verificó el entorno offline de las 4 VMs y las herramientas del anfitrión Linux Mint (`10.20.99.1`): el anfitrión tiene `node` v18.19.1 sin `npm` y `sudo` interactivo, por lo que para Fase 6 se descargará el tarball oficial de Node.js `v20.19.2` (linux-x64, idéntico a `pan01`) en `/tmp` para empaquetar las dependencias `npm` y `chart.js` antes de transferirlas por `rsync`.
- **Hallazgos en la auditoría inicial:**
  1. En `fw01` (OPNsense 26.7), el shell por defecto de `root` es `csh`, por lo que los scripts de automatización remotos se invocan mediante `/bin/sh` o `python3` vía entrada estándar (`stdin`).
  2. OPNsense 26.7 utiliza la estructura MVC en `/conf/config.xml` bajo `<OPNsense>` (`Firewall/Filter/rules`, `unboundplus`, `Kea/dhcp4`, `wireguard`, `Syslog`, `IDS`). Ya existe la regla `R-10 Acceso MGMT desde anfitrion` en `opt1`, que debe preservarse en todo momento.
  3. En las 3 VMs Debian (`pan01`, `vic01`, `atk01`), `/etc/network/interfaces` venía configurado como `dhcp` desde la plantilla `tpl-debian13`, lo que provocaba la coexistencia de direcciones `169.254.x.x` asignadas por `dhcpcd` junto a las IPs manuales. Se resolverá en Fase 1 con configuración estática limpia.
  4. En `vic01` no está instalado `apache2-utils` (`htpasswd`), pero sí `openssl` 3.5.10, por lo que el fichero `.htpasswd` para `/admin` se generará mediante `openssl passwd -6`.
- **Comandos clave ejecutados:**
  - `ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_centinel -N "" -C "centinellab-admin"`
  - `ssh-copy-id -i ~/.ssh/id_ed25519_centinel.pub alex@<IP>` y despliegue de `authorized_keys` en `fw01`.
  - Auditoría de `VBoxManage showvminfo`, `lvs`, `zpool status`, `ip -br a`, `ping -c 1 -W 2 8.8.8.8`.

## Fase 1 — Almacenamiento LVM (`lv_pgdata`), Red Persistente e Identidad Base
- **Decisiones técnicas:**
  - En `pan01` se creó `lv_pgdata` (`5G`, `ext4`, etiqueta `pgdata`) dentro del VG `vg_centinel`, migrando los datos iniciales de PostgreSQL 17 y montándolo en `/var/lib/postgresql` vía `/etc/fstab` (`defaults,noatime`), aislando datos de BD del sistema raíz (`/`) y logs (`/var/log`).
  - Se creó el script reproducible `/scripts/init_base.sh` que detecta automáticamente la interfaz de red activa (`enp0s3`), escribe `/etc/network/interfaces` en modo estático, deshabilita `dhcpcd` y elimina IPs APIPA (`169.254.x.x`) sin interrumpir la sesión SSH activa.
  - Se crearon las cuentas nominales `rperez`, `anavarro` y `jrubino` en `sudo` con autenticación exclusiva Ed25519 y auditoría en `/var/log/sudo.log`.
  - Se aplicó `/etc/ssh/sshd_config.d/99-centinellab.conf` (`PermitRootLogin no`, `PasswordAuthentication no`, `LogLevel VERBOSE`), añadiendo en `vic01` únicamente una excepción `Match User soporte_pyme` sin privilegios `sudo` para validar fuerza bruta SSH con `hydra` y `fail2ban`.
  - Todas las contraseñas generadas para pruebas locales se guardaron exclusivamente en `~/.config/centinellab/lab.env` (fuera del repositorio).
- **Comandos clave ejecutados:**
  - `lvcreate -L 5G -n lv_pgdata vg_centinel && mkfs.ext4 -L pgdata /dev/vg_centinel/lv_pgdata`
  - `/scripts/init_base.sh pan01 10.20.20.20/24 10.20.20.1 standard`
  - `/scripts/init_base.sh vic01 10.20.20.10/24 10.20.20.1 victim`
  - `/scripts/init_base.sh atk01 10.10.10.50/24 10.10.10.1 standard`

## Fase 2 — Cortafuegos OPNsense (`fw01`), Segmentación, DNS Unbound, DHCP Kea y VPN WireGuard
- **Decisiones técnicas:**
  - Se realizó backup previo `/root/config.xml.bak-fase2` y snapshot ZFS (`bectl create pre-fase2`) en `fw01`.
  - Se deshabilitó Outbound NAT (`mode=disabled`) para conservar la IP real del atacante (`10.10.10.50`) al cruzar hacia `lab_lan`.
  - Se configuraron las reglas `R-01`..`R-11` en el modelo MVC `OPNsense/Firewall/Filter/rules`, preservando `R-10` en `opt1` (`10.20.99.0/29 -> any`).
  - Se asignó `wg0` a `opt2` (`VPN`) en `<interfaces>` para que `pf` compile y active las reglas `R-11` sobre `wg0` y Unbound escuche también en `10.99.99.1:53`.
  - Se deshabilitó `dnsmasq` y se activó `Kea DHCPv4` en `lan` (`10.20.20.100–150`) con reservas estáticas por MAC para `vic01` (`08:00:27:3e:26:9c`) y `pan01` (`08:00:27:c0:0d:92`).
  - Se añadió un drop-in en `/usr/local/etc/unbound.opnsense.d/centinellab.conf` garantizando resolución directa A/CNAME e inversa PTR para toda la zona `centinellab.local`.
  - Se configuró destino remoto Syslog TCP (`10.20.20.20:514`, RFC 5424) en `OPNsense/Syslog/destinations`.
- **Incidencia real resuelta durante la fase:**
  - Al arrancar `kea-dhcp4` en `fw01`, un proceso `daemon` residual de `dhclient` sobre `vtnet1` (heredado de la instalación inicial) obtuvo la IP `10.20.20.100`, desplazando `10.20.20.1` y cortando temporalmente el enrutamiento desde `10.20.99.1` hacia `lab_lan`. Se detuvieron los procesos padres `daemon`/`dhclient`, se limpiaron `/var/db/dhclient.leases.*` y se reconfiguró `vtnet1` estáticamente en `10.20.20.1/24`.

## Fase 3 — Servicios de `vic01`, `fail2ban` y Centralización `rsyslog`
- **Decisiones técnicas:**
  - Se desplegó en `vic01` Nginx `:80` con el portal de Comercial Costa Tropical S.L. y `/admin` protegido mediante HTTP Basic Auth (`/etc/nginx/.htpasswd`, hash SHA-512 generado vía `openssl passwd -6`).
  - Se configuró `fail2ban` con backend `nftables-multiport` y `systemd` (para `sshd` en Debian 13) + `nginx-http-auth` (`findtime=60`, `maxretry=4`, `bantime=120`, ignorando `127.0.0.1/8`, `10.20.99.1` y `10.99.99.2`).
  - Se habilitó `rsyslog` en `vic01` con módulos `imfile` (`/var/log/fail2ban.log`, `/var/log/nginx/access.log`, `/var/log/nginx/error.log`) y reenvío TCP fiable (`omfwd` con cola en disco/memoria) hacia `10.20.20.20:514`.
  - En `pan01` se configuró `rsyslog` receptor (`imtcp` e `imudp` en `514`) guardando ficheros por host en `/var/log/centinellab/%FROMHOST-IP%.log`, un stream unificado en `/var/log/centinellab/stream.log` y reenvío UDP local a `127.0.0.1:1514`.
  - Se aplicó `nftables` en `pan01` para reforzar el aislamiento L2 dentro de `lab_lan` bloqueando explícitamente a `vic01` (`10.20.20.10`) hacia los puertos `3000` y `5432`.
- **Incidencias reales resueltas:**
  1. En Nginx, usar `return 200` dentro de `location /admin` omitía `auth_basic` por el orden de fases (`rewrite` antes de `access`); se sustituyó por `try_files $uri $uri/ /admin/index.html`, devolviendo `401` sin credenciales y `200` con autenticación válida.
  2. Se reinició `syslog-ng` en `fw01` una vez levantado `imtcp:514` en `pan01`, confirmando la recepción continua de `filterlog` y logs del sistema en `/var/log/centinellab/10.20.20.1.log`.
