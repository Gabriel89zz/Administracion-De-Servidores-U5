#!/usr/bin/env bash
set -euo pipefail

echo "[srv-web] Configurando Nginx HTTPS, PHP-FPM y montaje NFS..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y nginx openssl php-fpm php-mysql nfs-common ufw

# Montar almacenamiento compartido desde srv-data (10.50.0.30)
mkdir -p /var/www/html/shared_nfs
echo "10.50.0.30:/srv/almacenamiento/nfs_web /var/www/html/shared_nfs nfs4 defaults,_netdev 0 0" >> /etc/fstab
mount -a || true

# Generar certificado TLS autofirmado para web.empresa.local
mkdir -p /etc/nginx/ssl
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/nginx/ssl/empresa.key \
  -out /etc/nginx/ssl/empresa.crt \
  -subj "/C=MX/ST=Jalisco/L=Guadalajara/O=IngenieriaInformatica/CN=web.empresa.local"

# Aplicación web de verificación (HTML + consulta en vivo a MariaDB)
cat <<'EOF' > /var/www/html/index.php
<!DOCTYPE html>
<html lang="es">
<head><meta charset="UTF-8"><title>Portal Integrado HTTPS - Unidad 5</title></head>
<body style="font-family: Arial, sans-serif; margin: 40px;">
  <h1>Infraestructura Virtualizada Operativa (HTTPS / TLS)</h1>
  <p><strong>Servidor Web:</strong> <?php echo gethostname(); ?> (10.50.0.20)</p>
  <h2>Estado en Base de Datos (srv-data: 10.50.0.30)</h2>
  <?php
    $conn = @new mysqli("10.50.0.30", "app_web", "Secur3PassU5!", "infraestructura_u5");
    if ($conn->connect_error) {
        echo "<p style='color:red;'>Error de conexión a MariaDB: " . $conn->connect_error . "</p>";
    } else {
        $res = $conn->query("SELECT servicio, nodo, estado FROM estado_servicios");
        echo "<ul>";
        while ($row = $res->fetch_assoc()) {
            echo "<li><strong>{$row['servicio']}</strong> [{$row['nodo']}]: {$row['estado']}</li>";
        }
        echo "</ul>";
    }
  ?>
</body>
</html>
EOF

PHP_SOCK=$(find /run/php/ -name "php*-fpm.sock" | head -n 1)
cat <<EOF > /etc/nginx/sites-available/default
server {
    listen 80 default_server;
    return 301 https://\$host\$request_uri;
}

server {
    listen 443 ssl default_server;
    server_name web.empresa.local;

    ssl_certificate /etc/nginx/ssl/empresa.crt;
    ssl_certificate_key /etc/nginx/ssl/empresa.key;
    ssl_protocols TLSv1.2 TLSv1.3;

    root /var/www/html;
    index index.php index.html;

    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:${PHP_SOCK};
    }
}
EOF

nginx -t
systemctl restart nginx
systemctl enable nginx

ufw allow 80/tcp
ufw allow 443/tcp
ufw allow ssh
ufw --force enable

echo "[srv-web] Servidor Web HTTPS operativo en 10.50.0.20."
