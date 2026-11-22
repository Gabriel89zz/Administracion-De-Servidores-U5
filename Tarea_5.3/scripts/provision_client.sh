#!/usr/bin/env bash
set -euo pipefail

echo "[cli-test] Configurando cliente de validación y ejecutando pruebas..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y dnsutils curl mariadb-client nfs-common cifs-utils

echo "=== 1. IP asignada por DHCP ==="
ip -brief addr show

echo "=== 2. Resolución DNS (empresa.local via 10.50.0.10) ==="
dig @10.50.0.10 web.empresa.local +short
dig @10.50.0.10 db.empresa.local +short

echo "=== 3. Consumo de servicio Web HTTPS ==="
curl -k -s https://10.50.0.20 | head -n 15

echo "=== 4. Consulta directa a MariaDB ==="
mysql -h 10.50.0.30 -u app_web -p'Secur3PassU5!' -e "SELECT * FROM infraestructura_u5.estado_servicios;"
