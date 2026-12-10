#!/usr/bin/env bash
set -euo pipefail

echo "[srv-infra] Instalando BIND9 (DNS) e ISC-DHCP-Server..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y bind9 bind9utils isc-dhcp-server ufw

# --- Configuración BIND9 (Zona directa empresa.local e inversa 0.50.10.in-addr.arpa) ---
cat <<'EOF' > /etc/bind/named.conf.local
zone "empresa.local" {
    type master;
    file "/etc/bind/db.empresa.local";
};

zone "0.50.10.in-addr.arpa" {
    type master;
    file "/etc/bind/db.10.50.0";
};
EOF

cat <<'EOF' > /etc/bind/db.empresa.local
$TTL    604800
@       IN      SOA     ns1.empresa.local. admin.empresa.local. (
                              3         ; Serial
                         604800         ; Refresh
                          86400         ; Retry
                        2419200         ; Expire
                         604800 )       ; Negative Cache TTL
;
@       IN      NS      ns1.empresa.local.
ns1     IN      A       10.50.0.10
infra   IN      A       10.50.0.10
web     IN      A       10.50.0.20
db      IN      A       10.50.0.30
nas     IN      CNAME   db.empresa.local.
EOF

cat <<'EOF' > /etc/bind/db.10.50.0
$TTL    604800
@       IN      SOA     ns1.empresa.local. admin.empresa.local. (
                              3         ; Serial
                         604800         ; Refresh
                          86400         ; Retry
                        2419200         ; Expire
                         604800 )       ; Negative Cache TTL
;
@       IN      NS      ns1.empresa.local.
10      IN      PTR     ns1.empresa.local.
20      IN      PTR     web.empresa.local.
30      IN      PTR     db.empresa.local.
EOF

named-checkconf
named-checkzone empresa.local /etc/bind/db.empresa.local
systemctl restart named || systemctl restart bind9
systemctl enable named || true

# --- Configuración ISC-DHCP-Server en interfaz interna ---
IF_INT=$(ip -o -4 addr show | awk '/10\.50\.0\.10/ {print $2}')
sed -i "s/^INTERFACESv4=.*/INTERFACESv4=\"${IF_INT}\"/" /etc/default/isc-dhcp-server

cat <<'EOF' > /etc/dhcp/dhcpd.conf
option domain-name "empresa.local";
option domain-name-servers 10.50.0.10;
default-lease-time 600;
max-lease-time 7200;
authoritative;

subnet 10.50.0.0 netmask 255.255.255.0 {
  range 10.50.0.100 10.50.0.150;
  option routers 10.50.0.10;
  option subnet-mask 255.255.255.0;
  option domain-name-servers 10.50.0.10;
}
EOF

systemctl restart isc-dhcp-server
systemctl enable isc-dhcp-server

# Firewall UFW
ufw allow in on "${IF_INT}" to any port 53 proto any
ufw allow in on "${IF_INT}" to any port 67 proto udp
ufw allow ssh
ufw --force enable

echo "[srv-infra] DNS y DHCP operativos en 10.50.0.10."
