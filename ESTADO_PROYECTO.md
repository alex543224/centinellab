# ESTADO DEL PROYECTO — CentinelLab (2º ASIR)

**Última actualización:** 2026-12-18 11:22 CET  
**Fase actual:** Fase 3 completada (`v1.0-entorno-base`) → Siguiente paso: Fase 4 (Suricata IDS en `fw01`)

## Checklist por Fases
- [x] **Fase 0** — Auditoría inicial, SSH Ed25519 sin contraseña, aislamiento verificado y repositorio Git inicializado.
- [x] **Fase 1** — Almacenamiento LVM `lv_pgdata` en `pan01`, red estática persistente, cuentas nominales y endurecimiento SSH.
- [x] **Fase 2** — Cortafuegos OPNsense (`fw01`), segmentación, Unbound DNS, Kea DHCP, VPN WireGuard y Syslog.
- [x] **Fase 3** — Servicios `vic01` (Nginx + `/admin` HTTP Basic + `fail2ban`) y receptor `rsyslog` en `pan01`.
- [ ] **Fase 4** — Suricata IDS en `fw01` con reglas personalizadas y envío en tiempo real a `pan01`.
- [ ] **Fase 5** — PostgreSQL (`centinellab_db`, vistas SQL) y motor ingestor/parser en tiempo real.
- [ ] **Fase 6** — Panel Web SOC CentinelLab (Node.js + WebSocket + Chart.js local + `systemd`).
- [ ] **Fase 7** — Catálogo de 6 ataques en `atk01` y validación integral End-to-End.
- [ ] **Fase 8** — Base HA (Keepalived VRRP + guía replicación PG), `check_entorno.sh`, auditoría Git y tags finales.

## Estado actual de las VMs
| VM | IP / Red | Estado VirtualBox | Rol | Notas |
|---|---|---|---|---|
| `fw01` | `10.10.10.1` / `10.20.20.1` / `10.20.99.2` / `10.99.99.1` | Running (2 vCPU, 2 GB) | OPNsense 26.7 | Reglas R-01..R-11, DNS, DHCP, WireGuard, Syslog → `pan01` activo |
| `pan01` | `10.20.20.20/24` (`lab_lan`) | Running (2 vCPU, 2 GB) | Debian 13 SOC | `rsyslog` TCP/UDP 514 + `stream.log` + UDP local `1514` + `nftables` |
| `vic01` | `10.20.20.10/24` (`lab_lan`) | Running (1 vCPU, 1 GB) | Debian 13 Víctima | Nginx (`/` y `/admin`), `fail2ban` (`sshd`, `nginx-http-auth`), `rsyslog` TCP |
| `atk01` | `10.10.10.50/24` (`lab_wan`) | Running (2 vCPU, 2 GB) | Debian 13 Atacante | Red estática, SSH endurecido, pruebas HTTP/Syslog OK |

## Siguiente paso exacto
Ejecutar **Fase 4**: activar **Suricata IDS** (modo `pcap`, no IPS) sobre `vtnet0` (`wan`) en `fw01` con reglas locales personalizadas (`centinellab.rules`) para escaneos, ICMP flood, SYN flood, DDoS y fuerza bruta, verificando `eve.json` y llegada de alertas a `pan01`.
