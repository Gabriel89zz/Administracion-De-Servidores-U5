#!/usr/bin/env bash
set -euo pipefail

echo "[srv-backend] Configurando servicio interno aislado en Host-Only (192.168.56.20:8080)..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y python3 traceroute net-tools iputils-ping

# Servicio HTTP interno escuchando únicamente en la interfaz Host-Only
mkdir -p /opt/backend_app
cat <<'EOF' > /opt/backend_app/index.html
<!DOCTYPE html>
<html>
<head><title>Backend Aislado - Tarea 5.2</title></head>
<body>
  <h1>Servicio Backend (Red Host-Only: 192.168.56.20:8080)</h1>
  <p>Acceso permitido unicamente desde el segmento interno o via proxy en srv-gateway.</p>
</body>
</html>
EOF

cat <<'EOF' > /etc/systemd/system/backend-http.service
[Unit]
Description=Servicio HTTP Backend Aislado
After=network.target

[Service]
Type=simple
WorkingDirectory=/opt/backend_app
ExecStart=/usr/bin/python3 -m http.server 8080 --bind 192.168.56.20
Restart=always

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now backend-http.service

# Verificación de carpeta compartida desde el huésped backend
echo "Registro generado por srv-backend: $(date -Iseconds)" > /mnt/shared_host/backend_status.txt
echo "[srv-backend] Aprovisionamiento completado."
