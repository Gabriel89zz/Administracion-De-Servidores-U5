# Tarea 5.3: Proyecto Integrador de Virtualización de Servicios y Migración de Infraestructura

**Materia:** Administración de Servidores  
**Unidad:** 5 — Virtualización  

---

## 1. Arquitectura General

Topología cliente/servidor segura desplegada sobre una red interna segmentada (`10.50.0.0/24`) con salida controlada hacia la red física únicamente en el nodo frontal `srv-web`:

| Nodo | IP Segmento Interno | Servicios Alojados | Seguridad |
| :--- | :--- | :--- | :--- |
| `srv-infra` | `10.50.0.10/24` | **DNS** (BIND9 `empresa.local`) + **DHCP** (`10.50.0.100-150`) | UFW (53/UDP-TCP, 67/UDP, 22/TCP) |
| `srv-web` | `10.50.0.20/24` (+ Bridged) | **Web HTTPS** (Nginx + TLS 1.2/1.3 + PHP-FPM) + Cliente NFS | Redirección 80&rarr;443, UFW |
| `srv-data` | `10.50.0.30/24` | **Base de Datos** (MariaDB) + **Almacenamiento** (NFSv4 + Samba) | UFW restringido a `10.50.0.0/24` |
| `cli-test` | DHCP (`10.50.0.100+`) | Cliente de validación (`dig`, `curl`, `mysql`, `nfs-common`) | Segmento interno aislado |

---

## 2. Contenido del Repositorio

- [Vagrantfile](Vagrantfile): Definición declarativa de los 4 nodos y disco Thin Provisioning en `srv-data`.
- [scripts/provision_dns_dhcp.sh](scripts/provision_dns_dhcp.sh): Zonas directa/inversa BIND9 y pool DHCP.
- [scripts/provision_db_storage.sh](scripts/provision_db_storage.sh): MariaDB + exportación NFSv4 + recurso Samba.
- [scripts/provision_web_https.sh](scripts/provision_web_https.sh): Nginx HTTPS con certificado TLS y conexión dinámica a MariaDB.
- [scripts/provision_client.sh](scripts/provision_client.sh): Pruebas automatizadas de extremo a extremo.
- [scripts/snapshot_and_export_vbox.ps1](scripts/snapshot_and_export_vbox.ps1): Snapshot en caliente, fallo controlado, restauración y exportación OVA/OVF 2.0.
- [scripts/snapshot_and_export_hyperv.ps1](scripts/snapshot_and_export_hyperv.ps1): Checkpoint y exportación equivalente en Hyper-V.
- [MANUAL_RECONSTRUCCION.md](MANUAL_RECONSTRUCCION.md): Guía paso a paso para replicación y contingencia.
- [Tarea_5.3_Memoria_Tecnica_Final.pdf](Tarea_5.3_Memoria_Tecnica_Final.pdf): Memoria técnica final en PDF.
