#!/usr/bin/env bash
# Configura la interfaz del segmento LAN (red_corp_u5) en Debian 13 (XFCE/Server) o Ubuntu en VMware
# Uso:
#   sudo bash vmware_net.sh infra  <INTERFAZ_LAN_SEGMENT>
#   sudo bash vmware_net.sh web    <INTERFAZ_LAN_SEGMENT>
#   sudo bash vmware_net.sh data   <INTERFAZ_LAN_SEGMENT>
#   sudo bash vmware_net.sh client <INTERFAZ_LAN_SEGMENT>
set -euo pipefail

ROLE="${1:-}"
IF_LAN="${2:-}"

if [[ -z "$ROLE" || -z "$IF_LAN" ]]; then
  echo "Uso: sudo bash $0 <infra|web|data|client> <interfaz_lan_segment>"
  echo "Interfaces detectadas:"
  ip -brief link show
  exit 1
fi

case "$ROLE" in
  infra)  IP_CIDR="10.50.0.10/24" ;;
  web)    IP_CIDR="10.50.0.20/24" ;;
  data)   IP_CIDR="10.50.0.30/24" ;;
  client) IP_CIDR="dhcp" ;;
  *)
    echo "Rol invalido: usa infra, web, data o client"
    exit 1
    ;;
esac

if command -v nmcli >/dev/null 2>&1 && systemctl is-active --quiet NetworkManager; then
  CON_NAME="t53-lan-${IF_LAN}"
  nmcli con delete "$CON_NAME" 2>/dev/null || true
  if [[ "$IP_CIDR" == "dhcp" ]]; then
    nmcli con add type ethernet ifname "$IF_LAN" con-name "$CON_NAME" ipv4.method auto ipv4.dns "10.50.0.10" ipv6.method ignore autoconnect yes
  else
    nmcli con add type ethernet ifname "$IF_LAN" con-name "$CON_NAME" ipv4.method manual ipv4.addresses "$IP_CIDR" ipv6.method ignore autoconnect yes
  fi
  nmcli con up "$CON_NAME"
elif command -v netplan >/dev/null 2>&1; then
  if [[ "$IP_CIDR" == "dhcp" ]]; then
    cat <<EOF > /etc/netplan/99-t53-lan.yaml
network:
  version: 2
  ethernets:
    ${IF_LAN}:
      dhcp4: yes
      nameservers:
        addresses: [10.50.0.10]
EOF
  else
    cat <<EOF > /etc/netplan/99-t53-lan.yaml
network:
  version: 2
  ethernets:
    ${IF_LAN}:
      dhcp4: no
      addresses:
        - ${IP_CIDR}
EOF
  fi
  chmod 600 /etc/netplan/99-t53-lan.yaml
  netplan apply
else
  if [[ "$IP_CIDR" == "dhcp" ]]; then
    cat <<EOF > "/etc/network/interfaces.d/99-t53-${IF_LAN}"
auto ${IF_LAN}
iface ${IF_LAN} inet dhcp
EOF
  else
    cat <<EOF > "/etc/network/interfaces.d/99-t53-${IF_LAN}"
auto ${IF_LAN}
iface ${IF_LAN} inet static
    address ${IP_CIDR%/*}
    netmask 255.255.255.0
EOF
  fi
  ifdown "${IF_LAN}" 2>/dev/null || true
  ifup "${IF_LAN}"
fi

echo "Red configurada para ${ROLE} en ${IF_LAN}:"
ip -brief addr show "${IF_LAN}"
