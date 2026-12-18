# ESTADO DEL PROYECTO — CentinelLab (2º ASIR)

**Última actualización:** 2026-12-18 11:08 CET  
**Fase actual:** Fase 0 completada → Siguiente paso: Fase 1 (LVM `lv_pgdata`, red estática, identidad y endurecimiento SSH)

## Checklist por Fases
- [x] **Fase 0** — Auditoría inicial, SSH Ed25519 sin contraseña, aislamiento verificado y repositorio Git inicializado.
- [ ] **Fase 1** — Almacenamiento LVM `lv_pgdata` en `pan01`, red estática persistente, cuentas nominales y endurecimiento SSH.
- [ ] **Fase 2** — Cortafuegos OPNsense (`fw01`), segmentación, Unbound DNS, Kea DHCP, VPN WireGuard y Syslog.
- [ ] **Fase 3** — Servicios `vic01` (Nginx + `/admin` HTTP Basic + `fail2ban`) y receptor `rsyslog` en `pan01`.
- [ ] **Fase 4** — Suricata IDS en `fw01` con reglas personalizadas y envío en tiempo real a `pan01`.
- [ ] **Fase 5** — PostgreSQL (`centinellab_db`, vistas SQL) y motor ingestor/parser en tiempo real.
- [ ] **Fase 6** — Panel Web SOC CentinelLab (Node.js + WebSocket + Chart.js local + `systemd`).
- [ ] **Fase 7** — Catálogo de 6 ataques en `atk01` y validación integral End-to-End.
- [ ] **Fase 8** — Base HA (Keepalived VRRP + guía replicación PG), `check_entorno.sh`, auditoría Git y tags finales.

## Estado actual de las VMs
| VM | IP / Red | Estado VirtualBox | Rol | Notas |
|---|---|---|---|---|
| `fw01` | `10.10.10.1` (WAN) / `10.20.20.1` (LAN) / `10.20.99.2` (OPT1) | Running (2 vCPU, 2 GB) | OPNsense 26.7 | SSH Ed25519 OK (`root`), shell `csh` |
| `pan01` | `10.20.20.20` (`lab_lan`) | Running (2 vCPU, 2 GB) | Debian 13 SOC | SSH Ed25519 OK (`alex`), falta `lv_pgdata` y red estática |
| `vic01` | `10.20.20.10` (`lab_lan`) | Running (1 vCPU, 1 GB) | Debian 13 Víctima | SSH Ed25519 OK (`alex`), falta red estática, Nginx, fail2ban |
| `atk01` | `10.10.10.50` (`lab_wan`) | Running (2 vCPU, 2 GB) | Debian 13 Atacante | SSH Ed25519 OK (`alex`), herramientas auditoría listas |

## Servicios y Puertos Activos (al cierre de Fase 0)
- `fw01`: `sshd` (22), `unbound` (53), `dnsmasq` (53053), `lighttpd` (80, 443), `ntpd` (123).
- `pan01`: `sshd` (22), `postgresql` (5432 localhost), `rsyslog` (activo sin TCP/514 aún).
- `vic01`: `sshd` (22), `nginx` (instalado), `fail2ban` (instalado), `rsyslog` (instalado).
- `atk01`: `sshd` (22).

## Siguiente paso exacto
Ejecutar **Fase 1**: crear `lv_pgdata` (5G) en `pan01`, crear y ejecutar `/scripts/init_base.sh` en `pan01`, `vic01` y `atk01` para configurar hostname FQDN, IP estática sin `dhcpcd`/`169.254.x.x`, usuarios nominales (`rperez`, `anavarro`, `jrubino`), auditoría `sudo` y endurecimiento SSH.
