#!/usr/bin/env bash
# Prepara una VM Debian 13 (XFCE/Server) o Ubuntu en VMware Workstation para Tarea 5.2
# Uso:
#   sudo bash vmware_prep.sh gateway <INTERFAZ_HOST_ONLY>
#   sudo bash vmware_prep.sh backend <INTERFAZ_HOST_ONLY>
set -euo pipefail

ROLE="${1:-}"
IF_HO="${2:-}"

if [[ -z "$ROLE" || -z "$IF_HO" ]]; then
  echo "Uso: sudo bash $0 <gateway|backend> <interfaz_host_only>"
  echo "Interfaces detectadas actualmente:"
  ip -brief link show
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y open-vm-tools

# Montar carpetas compartidas de VMware y enlazar a /mnt/shared_host
mkdir -p /mnt/hgfs
if mountpoint -q /mnt/hgfs || vmhgfs-fuse .host:/ /mnt/hgfs -o allow_other 2>/dev/null; then
  echo "VMware Shared Folders montado en /mnt/hgfs"
fi
mkdir -p /mnt/hgfs/shared_data
ln -sfn /mnt/hgfs/shared_data /mnt/shared_host

# Asignar IP fija en la interfaz Host-Only según el rol
if [[ "$ROLE" == "gateway" ]]; then
  IP_HO="192.168.56.10/24"
elif [[ "$ROLE" == "backend" ]]; then
  IP_HO="192.168.56.20/24"
else
  echo "Rol invalido: usa gateway o backend"
  exit 1
fi

# Configurar red según el gestor disponible (NetworkManager en Debian XFCE, Netplan en Ubuntu, o ifupdown)
if command -v nmcli >/dev/null 2>&1 && systemctl is-active --quiet NetworkManager; then
  CON_NAME="t52-hostonly-${IF_HO}"
  nmcli con delete "$CON_NAME" 2>/dev/null || true
  nmcli con add type ethernet ifname "$IF_HO" con-name "$CON_NAME" ipv4.method manual ipv4.addresses "$IP_HO" ipv6.method ignore autoconnect yes
  nmcli con up "$CON_NAME"
elif command -v netplan >/dev/null 2>&1; then
  cat <<EOF > /etc/netplan/99-t52-hostonly.yaml
network:
  version: 2
  ethernets:
    ${IF_HO}:
      dhcp4: no
      addresses:
        - ${IP_HO}
EOF
  chmod 600 /etc/netplan/99-t52-hostonly.yaml
  netplan apply
else
  cat <<EOF > "/etc/network/interfaces.d/99-t52-${IF_HO}"
auto ${IF_HO}
iface ${IF_HO} inet static
    address ${IP_HO%/*}
    netmask 255.255.255.0
EOF
  ifdown "${IF_HO}" 2>/dev/null || true
  ifup "${IF_HO}"
fi

echo "Listo: ${ROLE} configurado con ${IP_HO} en ${IF_HO} y carpeta /mnt/shared_host"
ip -brief addr show
