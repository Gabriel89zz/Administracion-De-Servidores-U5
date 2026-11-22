# Tarea 5.2: Despliegue de Entorno Virtualizado y Gestión de Redes Virtuales

**Materia:** Administración de Servidores  
**Unidad:** 5 — Virtualización  

---

## 1. Descripción del Entorno

Esta carpeta contiene la automatización completa para desplegar servidores virtualizados en **múltiples hipervisores**, implementando segmentación de red (**Modo Puente / Bridged**, **NAT** y **Red Interna / Host-Only**) y compartición avanzada de recursos físicos (**vCPU dinámico**, **RAM dinámica / ballooning**, **Thin Provisioning** y **carpetas compartidas**).

### Estructura de archivos
```text
Tarea_5.2/
├── Vagrantfile                        # Orquestación VirtualBox (srv-gateway + srv-backend)
├── scripts/
│   ├── provision_gateway.sh           # Nginx proxy inverso + IP forwarding
│   ├── provision_backend.sh           # Servicio HTTP aislado en Host-Only
│   └── test_connectivity.sh           # Pruebas de ping, traceroute, curl y thin disk
├── hyperv/
│   └── deploy_hyperv.ps1              # Automatización PowerShell para Hyper-V
├── libvirt/
│   ├── net_nat.xml                    # Red virtual NAT en KVM/libvirt
│   ├── net_isolated.xml               # Red virtual aislada (Host-Only) en KVM/libvirt
│   └── vm_server.xml                  # Dominio VM con virtiofs, ballooning y qcow2 thin
├── Reporte_Redes_Virtuales.html       # Fuente del reporte técnico
└── Tarea_5.2_Reporte_Redes_Virtuales.pdf
```

---

## 2. Topología de Red Virtual Implementada

| Máquina Virtual | Adaptador 1 | Adaptador 2 | Adaptador 3 | Rol |
| :--- | :--- | :--- | :--- | :--- |
| `srv-gateway` | NAT (`10.0.2.15/24`) | **Bridged** (DHCP LAN física) | **Host-Only** (`192.168.56.10/24`) | Proxy inverso y frontera entre red física y backend |
| `srv-backend` | NAT (`10.0.2.15/24` solo provisión) | **Host-Only** (`192.168.56.20/24`) | — | Servicio backend aislado de la red física |

---

## 3. Instrucciones de Despliegue

### Entorno 1: VirtualBox + Vagrant
```powershell
cd Tarea_5.2
vagrant up
vagrant ssh srv-gateway -c "bash /vagrant/scripts/test_connectivity.sh"
```

### Entorno 2: Microsoft Hyper-V (PowerShell como Administrador)
```powershell
cd Tarea_5.2\hyperv
.\deploy_hyperv.ps1
```

### Entorno 3: KVM / libvirt (Linux Host)
```bash
sudo virsh net-define libvirt/net_nat.xml && sudo virsh net-start red-nat-u5
sudo virsh net-define libvirt/net_isolated.xml && sudo virsh net-start red-interna-backend
sudo qemu-img create -f qcow2 /var/lib/libvirt/images/u5-srv-backend.qcow2 20G
sudo virsh define libvirt/vm_server.xml && sudo virsh start u5-srv-backend
```

---

## 4. Pruebas de Aislamiento e Interconexión

1. **Acceso desde LAN física a `srv-gateway` (Bridged):** Responde en puerto `80` vía Nginx y reenvía la petición por el segmento Host-Only hacia `192.168.56.20:8080`.
2. **Aislamiento de `srv-backend`:** Un equipo externo en la red física **no puede** alcanzar directamente `192.168.56.20`; el tráfico queda contenido en el switch virtual privado/Host-Only.
3. **Compartición de recursos:**
   - Discos secundarios creados en modo **Thin Provisioning** (`VDI Standard`, `VHDX -Dynamic`, `qcow2`).
   - Carpeta compartida `./shared_data` montada en `/mnt/shared_host` con escritura verificada desde ambas VMs.
