#!/usr/bin/env bash
set -euo pipefail

echo "[srv-gateway] Actualizando e instalando herramientas de red y Nginx..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y nginx traceroute net-tools iputils-ping curl

# Habilitar reenvío IPv4 para pruebas de enrutamiento entre segmentos
sysctl -w net.ipv4.ip_forward=1
echo "net.ipv4.ip_forward=1" > /etc/sysctl.d/99-forwarding.conf

# Configurar Nginx como proxy inverso hacia srv-backend (192.168.56.20:8080)
cat <<'EOF' > /etc/nginx/sites-available/default
server {
    listen 80 default_server;
    server_name _;

    location / {
        proxy_pass http://192.168.56.20:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
EOF

systemctl restart nginx
systemctl enable nginx

# Prueba de escritura en carpeta compartida con el anfitrión
echo "Registro generado por srv-gateway: $(date -Iseconds)" > /mnt/shared_host/gateway_status.txt
echo "[srv-gateway] Aprovisionamiento completado."
