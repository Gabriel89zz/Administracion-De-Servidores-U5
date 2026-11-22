# Manual de Reconstrucción Paso a Paso — Tarea 5.3

Este manual permite replicar desde cero toda la infraestructura cliente/servidor de la Unidad 5 utilizando **Infraestructura como Código (IaC)** o mediante la **importación del appliance OVA/OVF**.

---

## Opción A: Reconstrucción Automatizada mediante Código (Vagrant + VirtualBox)

### Requisitos previos
- Oracle VirtualBox 7.0+
- HashiCorp Vagrant 2.3+
- 6 GB de RAM libre y 4 núcleos de CPU disponibles

### Pasos de despliegue
1. Clonar o ubicarse en la carpeta `Tarea_5.3/`:
   ```powershell
   cd "Unidad 5\Tarea_5.3"
   ```
2. Levantar los nodos en orden de dependencia (primero infraestructura y datos, luego web y cliente):
   ```powershell
   vagrant up srv-infra
   vagrant up srv-data
   vagrant up srv-web
   vagrant up cli-test
   ```
3. Verificar conectividad integral desde `cli-test`:
   ```powershell
   vagrant ssh cli-test -c "dig @10.50.0.10 web.empresa.local +short"
   vagrant ssh cli-test -c "curl -k https://10.50.0.20"
   ```

---

## Opción B: Migración y Réplica mediante Appliance OVA/OVF

1. **Exportar plantilla desde el entorno origen:**
   ```powershell
   .\scripts\snapshot_and_export_vbox.ps1
   ```
   Esto genera el archivo `exports/U5_T53_srv-web.ova` bajo estándar **OVF 2.0** con manifiesto SHA-256.

2. **Importar en el hipervisor destino (VirtualBox, VMware ESXi o Proxmox VE):**
   - **VirtualBox:** `VBoxManage import exports/U5_T53_srv-web.ova`
   - **Proxmox VE:** `qm importovf 200 U5_T53_srv-web.ovf local-lvm`
   - **VMware ESXi:** *Deploy OVF Template* desde vSphere Client seleccionando el `.ova`.

---

## Opción C: Protocolo de Contingencia y Restauración con Snapshots

1. **Crear instantánea de línea base** antes de cualquier cambio de configuración:
   ```powershell
   VBoxManage snapshot U5_T53_srv-web take "snap-estable-produccion" --live
   ```
2. **Ante un fallo crítico** (ej. corrupción de `/etc/nginx/sites-available/default` o actualización fallida):
   ```powershell
   VBoxManage controlvm U5_T53_srv-web poweroff
   VBoxManage snapshot U5_T53_srv-web restore "snap-estable-produccion"
   VBoxManage startvm U5_T53_srv-web --type headless
   ```
3. **Validar recuperación:** Confirmar código `HTTP 200` en `https://10.50.0.20` y consulta exitosa a `MariaDB (10.50.0.30)`.
