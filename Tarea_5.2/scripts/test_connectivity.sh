#!/usr/bin/env bash
set -euo pipefail

echo "============================================================"
echo " PRUEBAS DE CONECTIVIDAD, ENRUTAMIENTO Y AISLAMIENTO (T5.2)"
echo "============================================================"

echo -e "\n1. Interfaces de red locales:"
ip -brief addr show

echo -e "\n2. Ping desde srv-gateway hacia srv-backend (Red Host-Only 192.168.56.20):"
ping -c 3 192.168.56.20

echo -e "\n3. Traza de ruta hacia srv-backend:"
traceroute -n 192.168.56.20

echo -e "\n4. Acceso al servicio backend a traves del segmento Host-Only:"
curl -s -i http://192.168.56.20:8080 | head -n 12

echo -e "\n5. Verificacion de carpeta compartida con el anfitrion (/mnt/shared_host):"
ls -lh /mnt/shared_host

echo -e "\n6. Verificacion de discos (Thin Provisioning VDI):"
lsblk -o NAME,SIZE,TYPE,MOUNTPOINT
