# Tarea 5.1: Estudio Analítico de Arquitecturas de Virtualización e Hipervisores

**Materia:** Administración de Servidores  
**Carrera:** Ingeniería en Informática  
**Unidad:** 5 — Virtualización  

---

## 1. Principios de Virtualización

La virtualización consiste en abstraer los recursos físicos de un servidor (CPU, memoria RAM, almacenamiento y red) mediante una capa de software denominada **Monitor de Máquina Virtual (VMM)** o **Hipervisor**, permitiendo ejecutar múltiples sistemas operativos aislados sobre un mismo hardware físico.

### Mecanismos fundamentales en arquitectura x86_64
- **Asistencia por Hardware (Intel VT-x / AMD-V):** Introduce un modo de ejecución privilegiado adicional (*VMX root* / *Ring -1*) para que el hipervisor gestione las instrucciones privilegiadas de los sistemas invitados (*guests*) sin recurrir a la costosa traducción binaria.
- **Virtualización de Memoria (EPT / RVI):** *Extended Page Tables* (Intel) y *Rapid Virtualization Indexing* (AMD) permiten traducir direcciones virtuales del invitado a direcciones físicas del host directamente en hardware.
- **Virtualización de E/S (SR-IOV / VirtIO):** *VirtIO* proporciona controladores paravirtualizados de alto rendimiento; *SR-IOV* permite que una tarjeta física (NIC/HBA) se particione en múltiples Funciones Virtuales (VF) asignables directamente a cada VM.

---

## 2. Clasificación de Arquitecturas

### 2.1 Hipervisores Tipo 1 (Bare-Metal)
Se ejecutan directamente sobre el hardware físico del servidor, sin un sistema operativo de propósito general subyacente.
- **Ejemplos:** Proxmox VE (basado en kernel Linux + KVM), VMware ESXi (VMkernel), Microsoft Hyper-V Server.
- **Uso ideal:** Centros de datos, clústeres de alta disponibilidad, entornos empresariales de producción.

```mermaid
graph TB
    subgraph "Hipervisor Tipo 1 (Bare-Metal)"
        VM1["VM 1 (Linux + App)"]
        VM2["VM 2 (Windows Server + App)"]
        VM3["VM 3 (BSD + App)"]
        H1["Hipervisor Bare-Metal (ESXi / Hyper-V / Proxmox VE)"]
        HW1["Hardware Físico (CPU VT-x/AMD-V, RAM, NIC, NVMe)"]
        VM1 --> H1
        VM2 --> H1
        VM3 --> H1
        H1 --> HW1
    end
```

### 2.2 Hipervisores Tipo 2 (Hosted)
Se instalan como una aplicación sobre un sistema operativo anfitrión convencional (Windows, Linux o macOS), delegando en este la planificación de hardware y drivers.
- **Ejemplos:** Oracle VirtualBox, VMware Workstation/Player, QEMU/KVM en modo escritorio.
  > **Nota técnica sobre KVM/QEMU:** Aunque en taxonomías académicas suele agruparse con entornos *hosted* cuando se gestiona desde un SO Linux completo con QEMU en espacio de usuario, **KVM** (*Kernel-based Virtual Machine*) convierte al kernel Linux en un hipervisor con capacidades Tipo 1 (ejecución directa en Ring -1), mientras **QEMU** aporta la emulación de dispositivos en espacio de usuario.
- **Uso ideal:** Desarrollo, pruebas de laboratorio, docencia, entornos de escritorio.

```mermaid
graph TB
    subgraph "Hipervisor Tipo 2 (Hosted)"
        VM1["VM 1 (Guest OS + App)"]
        VM2["VM 2 (Guest OS + App)"]
        H2["Hipervisor Tipo 2 (VirtualBox / VMware Workstation)"]
        OS["Sistema Operativo Anfitrión (Windows / Linux / macOS)"]
        HW2["Hardware Físico"]
        VM1 --> H2
        VM2 --> H2
        H2 --> OS
        OS --> HW2
    end
```

### 2.3 Contenedores de Sistema Operativo
Virtualización a nivel de sistema operativo: todos los contenedores comparten el mismo kernel del anfitrión, logrando aislamiento mediante **namespaces** (PID, NET, MNT, UTS, IPC, USER) y control de recursos mediante **cgroups** (*Control Groups*).
- **Ejemplos:** Docker, LXC/LXD, Podman, containerd.
- **Uso ideal:** Microservicios, CI/CD, despliegue denso y elástico en la nube.

```mermaid
graph TB
    subgraph "Contenedores de Sistema Operativo"
        C1["Contenedor 1 (Bins/Libs + App A)"]
        C2["Contenedor 2 (Bins/Libs + App B)"]
        C3["Contenedor 3 (Bins/Libs + App C)"]
        ENG["Motor de Contenedores (Docker / LXC / containerd)"]
        KRN["Kernel Compartido del SO Anfitrión (cgroups + namespaces)"]
        HW3["Hardware Físico"]
        C1 --> ENG
        C2 --> ENG
        C3 --> ENG
        ENG --> KRN
        KRN --> HW3
    end
```

---

## 3. Tabla Comparativa Técnica

| Criterio de Evaluación | Hipervisor Tipo 1 (Bare-Metal) | Hipervisor Tipo 2 (Hosted) | Contenedores de SO |
| :--- | :--- | :--- | :--- |
| **Sobrecarga de hardware (Overhead)** | **Muy baja (2% – 5%)**. Acceso casi directo a CPU/RAM vía VT-x/AMD-V y EPT/RVI sin SO intermedio. | **Media-Alta (10% – 20%)**. El SO anfitrión consume recursos y añade cambios de contexto en E/S. | **Mínima (< 1% – 2%)**. No emula hardware ni arranca kernels invitados; procesos nativos aislados. |
| **Administración de memoria (Overcommit / Ballooning)** | **Avanzada**. Soporta *overcommit*, *Memory Ballooning* (virtio-balloon/vmmemctl), *Transparent Page Sharing* (TPS) / KSM y compresión de memoria. | **Limitada**. Depende del gestor de memoria del SO anfitrión; *overcommit* restringido para evitar paginación excesiva (*swapping*). | **Dinámica por cgroups**. No requiere *ballooning*; la RAM no usada queda libre para el host. Soporta límites duros/blandos (`--memory`, `--memory-reservation`). |
| **Soporte de almacenamiento compartido** | **Nativo y empresarial**. VMFS, NFS, iSCSI, Fibre Channel, Ceph/RBD, vSAN, CSV; permite migración en vivo (*Live Migration* / vMotion). | **Básico / Local**. Carpetas compartidas y discos virtuales locales (VDI, VMDK); soporte limitado o manual para iSCSI/NFS dentro del guest. | **Volúmenes persistentes**. Drivers CSI, volúmenes locales, NFS, CephFS, GlusterFS y almacenamiento en la nube desacoplado del ciclo de vida del contenedor. |
| **Rendimiento de red** | **Óptimo**. *vSwitches* dedicados, drivers paravirtualizados (`vmxnet3`, `virtio-net`), soporte VLAN 802.1Q, LACP y *SR-IOV* / DPDK a velocidad de línea. | **Moderado**. Traducción de paquetes a través de la pila TCP/IP del SO anfitrión (NAT/Bridge), mayor latencia y menor PPS. | **Casi nativo**. Interfaces `veth` conectadas a *Linux Bridge* o *Overlay* (VXLAN); con modo `--network host` iguala el rendimiento físico. |

---

## 4. Criterio de Selección por Escala Organizacional

- **PyMEs / Laboratorios / Desarrollo:** Hipervisores Tipo 2 (VirtualBox, VMware Workstation) o contenedores Docker para pruebas rápidas en estaciones de trabajo existentes.
- **Mediana Empresa / Servidores On-Premise:** Hipervisores Tipo 1 gratuitos o *open-source* como **Proxmox VE** o **Hyper-V Server**, combinando VMs tradicionales con contenedores LXC para consolidar servicios (DNS, Web, BD) con respaldo centralizado.
- **Gran Empresa / Data Center / Nube:** Clústeres Tipo 1 (**VMware ESXi / vSphere**, **Proxmox VE Cluster con Ceph**, **KVM + OpenStack**) para cargas críticas multi-SO con alta disponibilidad (HA) y migración en vivo, complementados con orquestadores de contenedores (**Kubernetes**) para aplicaciones modernas.
