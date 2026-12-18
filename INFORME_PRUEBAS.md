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
