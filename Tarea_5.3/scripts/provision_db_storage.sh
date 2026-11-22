#!/usr/bin/env bash
set -euo pipefail

echo "[srv-data] Configurando MariaDB, Almacenamiento NFSv4 y Samba..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y mariadb-server nfs-kernel-server samba ufw

# Formatear y montar disco secundario Thin Provisioning (/dev/sdb) si existe
if [ -b /dev/sdb ] && ! blkid /dev/sdb >/dev/null 2>&1; then
    mkfs.ext4 -F /dev/sdb
    mkdir -p /srv/almacenamiento
    echo "/dev/sdb /srv/almacenamiento ext4 defaults 0 2" >> /etc/fstab
    mount -a
else
    mkdir -p /srv/almacenamiento
fi

mkdir -p /srv/almacenamiento/nfs_web /srv/almacenamiento/samba_proyectos
chmod 775 /srv/almacenamiento/nfs_web /srv/almacenamiento/samba_proyectos
chown nobody:nogroup /srv/almacenamiento/nfs_web

# --- MariaDB ---
sed -i 's/^bind-address.*/bind-address = 10.50.0.30/' /etc/mysql/mariadb.conf.d/50-server.cnf
systemctl restart mariadb
systemctl enable mariadb

mysql -u root <<'EOF'
CREATE DATABASE IF NOT EXISTS infraestructura_u5;
CREATE USER IF NOT EXISTS 'app_web'@'10.50.0.%' IDENTIFIED BY 'Secur3PassU5!';
GRANT ALL PRIVILEGES ON infraestructura_u5.* TO 'app_web'@'10.50.0.%';
FLUSH PRIVILEGES;
USE infraestructura_u5;
CREATE TABLE IF NOT EXISTS estado_servicios (
    id INT AUTO_INCREMENT PRIMARY KEY,
    servicio VARCHAR(50) NOT NULL,
    nodo VARCHAR(50) NOT NULL,
    estado VARCHAR(20) NOT NULL,
    actualizado TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
INSERT INTO estado_servicios (servicio, nodo, estado) VALUES
('DNS + DHCP', 'srv-infra (10.50.0.10)', 'ACTIVO'),
('Web HTTPS', 'srv-web (10.50.0.20)', 'ACTIVO'),
('MariaDB + NFS/SMB', 'srv-data (10.50.0.30)', 'ACTIVO');
EOF

# --- NFSv4 ---
echo "/srv/almacenamiento/nfs_web 10.50.0.0/24(rw,sync,no_subtree_check,no_root_squash)" > /etc/exports
exportfs -ra
systemctl restart nfs-kernel-server
systemctl enable nfs-kernel-server

# --- Samba ---
cat <<'EOF' >> /etc/samba/smb.conf

[proyectos]
   path = /srv/almacenamiento/samba_proyectos
   browseable = yes
   read only = no
   guest ok = yes
EOF
systemctl restart smbd
systemctl enable smbd

# Firewall UFW: solo segmento interno 10.50.0.0/24
ufw allow from 10.50.0.0/24 to any port 3306 proto tcp
ufw allow from 10.50.0.0/24 to any port 2049 proto tcp
ufw allow from 10.50.0.0/24 to any port 445 proto tcp
ufw allow ssh
ufw --force enable

echo "[srv-data] MariaDB, NFS y Samba operativos en 10.50.0.30."
