# ESTADO DEL PROYECTO — CentinelLab (2º ASIR)

**Última actualización:** 2026-12-18 11:20 CET  
**Fase actual:** Fase 2 completada → Siguiente paso: Fase 3 (Servicios de `vic01`, `fail2ban` y receptor `rsyslog` en `pan01`)

## Checklist por Fases
- [x] **Fase 0** — Auditoría inicial, SSH Ed25519 sin contraseña, aislamiento verificado y repositorio Git inicializado.
- [x] **Fase 1** — Almacenamiento LVM `lv_pgdata` en `pan01`, red estática persistente, cuentas nominales y endurecimiento SSH.
- [x] **Fase 2** — Cortafuegos OPNsense (`fw01`), segmentación, Unbound DNS, Kea DHCP, VPN WireGuard y Syslog.
- [ ] **Fase 3** — Servicios `vic01` (Nginx + `/admin` HTTP Basic + `fail2ban`) y receptor `rsyslog` en `pan01`.
- [ ] **Fase 4** — Suricata IDS en `fw01` con reglas personalizadas y envío en tiempo real a `pan01`.
- [ ] **Fase 5** — PostgreSQL (`centinellab_db`, vistas SQL) y motor ingestor/parser en tiempo real.
- [ ] **Fase 6** — Panel Web SOC CentinelLab (Node.js + WebSocket + Chart.js local + `systemd`).
- [ ] **Fase 7** — Catálogo de 6 ataques en `atk01` y validación integral End-to-End.
- [ ] **Fase 8** — Base HA (Keepalived VRRP + guía replicación PG), `check_entorno.sh`, auditoría Git y tags finales.

## Estado actual de las VMs
| VM | IP / Red | Estado VirtualBox | Rol | Notas |
|---|---|---|---|---|
| `fw01` | `10.10.10.1` / `10.20.20.1` / `10.20.99.2` / `10.99.99.1` | Running (2 vCPU, 2 GB) | OPNsense 26.7 | Reglas R-01..R-11, Unbound, Kea DHCP, WireGuard `wg0`, Syslog TCP/514 |
| `pan01` | `10.20.20.20/24` (`lab_lan`) | Running (2 vCPU, 2 GB) | Debian 13 SOC | `lv_pgdata` 5G montado, red estática, SSH endurecido |
| `vic01` | `10.20.20.10/24` (`lab_lan`) | Running (1 vCPU, 1 GB) | Debian 13 Víctima | Red estática, SSH endurecido + `soporte_pyme` controlado |
| `atk01` | `10.10.10.50/24` (`lab_wan`) | Running (2 vCPU, 2 GB) | Debian 13 Atacante | Red estática, SSH endurecido, segmentación validada |

## Servicios y Puertos Activos (al cierre de Fase 2)
- `fw01`: `unbound` (53 en `10.20.20.1`, `10.20.99.2`, `10.99.99.1`), `kea-dhcp4` (`10.20.20.1:67`), WireGuard `wg0` (`*:51820`), `syslog-ng` → `10.20.20.20:514/tcp`, `sshd` (22), `lighttpd` (443).
- `pan01`: `sshd` (22), `postgresql` (5432 localhost), `rsyslog` (pendiente receptor TCP/UDP 514 en Fase 3).
- `vic01`: `sshd` (22), pendiente Nginx y `fail2ban` en Fase 3.
- `atk01`: `sshd` (22).

## Siguiente paso exacto
Ejecutar **Fase 3**: configurar Nginx + ruta `/admin` HTTP Basic Auth + `fail2ban` (`sshd` y `nginx-http-auth`) + cliente `rsyslog` (`imfile` + TCP/514) en `vic01`, y configurar receptor `rsyslog` (TCP/UDP 514 + salida por host + stream local) + aislamiento de red local hacia puertos 3000/5432 en `pan01`.
