# INFORME DE PRUEBAS Y VALIDACIÓN — CentinelLab

---

## FASE 0 — Auditoría Inicial, Acceso SSH por Clave y Aislamiento

### P0-01: Acceso SSH Ed25519 sin contraseña por alias (`fw01`, `pan01`, `vic01`, `atk01`)
```text
fw01 -> OPNsense.internal
pan01 -> tpl-debian13
vic01 -> tpl-debian13
atk01 -> tpl-debian13
```
**Veredicto:** `PASS`

### P0-02: Inventario hardware, almacenamiento, red y consumo de RAM del laboratorio
```text
=== HOST LINUX MINT ===
Linux administrador-System-Product-Name 6.8.0-38-generic #38-Ubuntu SMP PREEMPT_DYNAMIC Fri Jun  7 15:25:01 UTC 2024 x86_64 x86_64 x86_64 GNU/Linux
               total       usado       libre  compartido   búf/caché  disponible
Mem:            14Gi       9,1Gi       592Mi        96Mi       5,7Gi       5,9Gi
"pan01" {a2f64298-1888-4c52-8305-2b82105b3d51}
"vic01" {1a178ad2-35a1-49db-8a27-6e4160873ca5}
"atk01" {891f8f2e-e2a1-4f84-88fe-e583bc9c38e8}
"fw01" {468c2547-ca8a-4f42-80b2-02dec9278929}

=== FW01 ===
OPNsense 26.7 (amd64) - FreeBSD 15.1-RELEASE-p1
vCPU: 2 | RAM_bytes: 2094583808 (~2 GB)
zpool zroot: ONLINE (0 errors)
vtnet0 (lab_wan): 10.10.10.1/24 (MAC 08:00:27:35:7b:29)
vtnet1 (lab_lan): 10.20.20.1/24 (MAC 08:00:27:86:ec:50)
vtnet2 (vboxnet0): 10.20.99.2/29 (MAC 08:00:27:dc:b9:ac)

=== PAN01 ===
Debian GNU/Linux 13 (trixie) | Kernel 6.12.122+deb13-amd64 | 2 vCPU | 1,9Gi RAM
enp0s3 (lab_lan): 10.20.20.20/24 (MAC 08:00:27:c0:0d:92)
vg_centinel: lv_root (<4,66g), lv_var_log (2,79g), lv_swap (952m), libre ~6,14g

=== VIC01 ===
Debian GNU/Linux 13 (trixie) | Kernel 6.12.122+deb13-amd64 | 1 vCPU | 967Mi RAM
enp0s3 (lab_lan): 10.20.20.10/24 (MAC 08:00:27:3e:26:9c)

=== ATK01 ===
Debian GNU/Linux 13 (trixie) | Kernel 6.12.122+deb13-amd64 | 2 vCPU | 1,9Gi RAM
enp0s3 (lab_wan): 10.10.10.50/24 (MAC 08:00:27:96:c1:9a)
```
**Veredicto:** `PASS`

### P0-03: Verificación de aislamiento total (0 % salida a Internet en las 4 VMs)
```text
fw01:  1 packets transmitted, 0 packets received, 100.0% packet loss (ISOLATED_EXIT=2)
pan01: 1 packets transmitted, 0 received, +1 errors, 100% packet loss (ISOLATED_EXIT=1)
vic01: 1 packets transmitted, 0 received, +1 errors, 100% packet loss (ISOLATED_EXIT=1)
atk01: 1 packets transmitted, 0 received, 100% packet loss (ISOLATED_EXIT=1)
```
**Veredicto:** `PASS`

---

## FASE 1 — Almacenamiento LVM (`lv_pgdata`), Red Persistente e Identidad

### P1-01: Volumen LVM `lv_pgdata` (5 GB) y PostgreSQL activo en `pan01`
```text
  LV         VG          LSize   Attr      
  lv_pgdata  vg_centinel   5,00g -wi-ao----
  lv_root    vg_centinel  <4,66g -wi-ao----
  lv_swap    vg_centinel 952,00m -wi-ao----
  lv_var_log vg_centinel   2,79g -wi-ao----
S.ficheros                         Tamaño Usados  Disp Uso% Montado en
/dev/mapper/vg_centinel-lv_root      4,6G   2,2G  2,2G  50% /
/dev/mapper/vg_centinel-lv_var_log   2,7G    50M  2,5G   2% /var/log
/dev/mapper/vg_centinel-lv_pgdata    4,9G    40M  4,6G   1% /var/lib/postgresql
```
**Veredicto:** `PASS`

### P1-02: Hostnames FQDN y red estática persistente (sin APIPA 169.254.x.x)
```text
[pan01] pan01.centinellab.local | enp0s3 UP 10.20.20.20/24 | iface enp0s3 inet static
[vic01] vic01.centinellab.local | enp0s3 UP 10.20.20.10/24 | iface enp0s3 inet static
[atk01] atk01.centinellab.local | enp0s3 UP 10.10.10.50/24 | iface enp0s3 inet static
```
**Veredicto:** `PASS`

### P1-03: Login SSH nominal Ed25519 (`rperez@pan01`) y rechazo de `root`
```text
rperez
pan01.centinellab.local
SUDO_OK

root@10.20.20.20: Permission denied (publickey).
ROOT_SSH_REJECTED_OK (exit=255)
```
**Veredicto:** `PASS`

---

## FASE 2 — Cortafuegos OPNsense, Segmentación, Unbound DNS, Kea DHCP y WireGuard

### P2-01: Segmentación y enrutamiento desde `atk01` (`10.10.10.50`)
```text
--- Ping a vic01 (10.20.20.10) ---
64 bytes from 10.20.20.10: icmp_seq=1 ttl=63 time=0.484 ms
64 bytes from 10.20.20.10: icmp_seq=2 ttl=63 time=0.917 ms
0% packet loss

--- Puertos permitidos en vic01 (80, 22) ---
Connection to 10.20.20.10 80 port [tcp/http] succeeded!
Connection to 10.20.20.10 22 port [tcp/ssh] succeeded!

--- Puertos bloqueados hacia pan01 (3000, 5432, 22) ---
nc: connect to 10.20.20.20 port 3000 (tcp) timed out -> BLOCKED_3000_PASS
nc: connect to 10.20.20.20 port 5432 (tcp) timed out -> BLOCKED_5432_PASS
nc: connect to 10.20.20.20 port 22 (tcp) timed out   -> BLOCKED_22_PASS

--- Puertos bloqueados hacia fw01 WAN (22, 443) ---
nc: connect to 10.10.10.1 port 22 (tcp) timed out  -> BLOCKED_FW_22_PASS
nc: connect to 10.10.10.1 port 443 (tcp) timed out -> BLOCKED_FW_443_PASS

--- Aislamiento total (8.8.8.8) ---
2 packets transmitted, 0 received, 100% packet loss -> ISOLATION_PASS
```
**Veredicto:** `PASS`

### P2-02: Resolución DNS directa (A / CNAME) e inversa (PTR) contra `10.20.20.1`
```text
[pan01 & vic01]
fw01.centinellab.local  -> 10.20.99.2 10.20.20.1
vic01.centinellab.local -> 10.20.20.10
pan01.centinellab.local -> 10.20.20.20
atk01.centinellab.local -> 10.10.10.50
web.centinellab.local   -> 10.20.20.10
soc.centinellab.local   -> 10.20.20.20
PTR 10.20.20.1          -> fw01.centinellab.local.
PTR 10.20.20.10         -> vic01.centinellab.local.
PTR 10.20.20.20         -> pan01.centinellab.local.
PTR 10.10.10.50         -> atk01.centinellab.local.
```
**Veredicto:** `PASS`

### P2-03: Kea DHCPv4, WireGuard (`wg0`) y Reglas R-11 activas en `pf`
```text
kea-dhcp4 escuchando en 10.20.20.1:67 (pool 10.20.20.100-10.20.20.150, reservas vic01 08:00:27:3e:26:9c -> 10.20.20.10 y pan01 08:00:27:c0:0d:92 -> 10.20.20.20)
WireGuard wg0 UP 10.99.99.1/29 puerto UDP 51820, peer host-mint (10.99.99.2/32) configurado
pfctl -sr sobre wg0: pass TCP 22, 3000, 5432 a 10.20.20.0/24 y TCP/UDP 53 a 10.20.20.1
syslog-ng destino 10.20.20.20:514/tcp configurado
```
**Veredicto:** `PASS`

---

## FASE 3 — Servicios de `vic01`, `fail2ban` y Centralización `rsyslog`

### P3-01: Portal Nginx y protección `/admin` en `vic01` desde `atk01`
```text
GET / -> HTTP 200
GET /admin (sin auth) -> HTTP 401
GET /admin/ (auth) -> HTTP 200
```
**Veredicto:** `PASS`

### P3-02: Jails `fail2ban` activas (`sshd` y `nginx-http-auth`)
```text
Status for the jail: sshd (Filter: systemd, Actions: Currently banned: 0)
Status for the jail: nginx-http-auth (Filter: /var/log/nginx/error.log, Actions: Currently banned: 0)
```
**Veredicto:** `PASS`

### P3-03: Recepción Syslog en tiempo real (< 2 s) desde `vic01` y `fw01` en `pan01` + aislamiento L2
```text
/var/log/centinellab/10.20.20.10.log:123:2026-12-18T11:18:37+01:00 10.20.20.10 vic01 centinel-test: PoC Fase 3: verificacion syslog TCP (centinel-test-1797589119)
/var/log/centinellab/10.20.20.1.log: 2026-12-18T11:19:01+00:00 10.20.20.1 OPNsense.internal filterlog[92570]... 10.10.10.50,10.20.20.10,48078,80...
VIC_TO_PAN_5432_BLOCKED_PASS
VIC_TO_PAN_3000_BLOCKED_PASS
```
**Veredicto:** `PASS`
