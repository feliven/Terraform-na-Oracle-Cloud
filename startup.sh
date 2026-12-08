#!/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

APP_USER="ubuntu"
APP_HOME="/home/ubuntu"
APP_DIR="$APP_HOME/Flask-crie-uma-webapp-com-Python"

# Libera portas HTTP (80) e HTTPS (443) no firewall local
iptables -I INPUT 1 -m state --state NEW -p tcp --dport 80 -j ACCEPT
iptables -I INPUT 1 -m state --state NEW -p tcp --dport 443 -j ACCEPT
mkdir -p /etc/iptables
netfilter-persistent save || iptables-save > /etc/iptables/rules.v4

# Atualiza pacotes e instala dependencias
apt-get update
apt-get upgrade -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold"
apt-get install -y \
  mysql-server \
  pkg-config \
  default-libmysqlclient-dev \
  build-essential \
  python3-venv \
  python3-pip \
  git

# Inicia e habilita o MySQL e cria usuario admin
systemctl enable --now mysql

mysql <<'SQL'
CREATE USER IF NOT EXISTS 'admin'@'localhost' IDENTIFIED BY 'nkdfn@RIBFJB%&221';
GRANT ALL PRIVILEGES ON *.* TO 'admin'@'localhost' WITH GRANT OPTION;
FLUSH PRIVILEGES;
SQL

# Clona o repositorio na home do usuario padrao
if [ ! -d "$APP_DIR" ]; then
  git clone https://github.com/feliven/Flask-crie-uma-webapp-com-Python.git "$APP_DIR"
fi

# Cria ambiente virtual Python e instala dependencias
python3 -m venv "$APP_DIR/.venv"
"$APP_DIR/.venv/bin/pip" install --upgrade pip
"$APP_DIR/.venv/bin/pip" install -r "$APP_DIR/requirements.txt"

# Grava o .env vindo do Terraform
printf '%s' "${env_file_b64}" | base64 -d > "$APP_DIR/.env"
chmod 600 "$APP_DIR/.env"

chown -R "$APP_USER:$APP_USER" "$APP_DIR"

# Prepara o banco de dados
cd "$APP_DIR"
sudo -u "$APP_USER" "$APP_DIR/.venv/bin/python" prepara_db.py

# Grava os certificados SSL da Cloudflare vindos do Terraform
mkdir -p /etc/ssl/cloudflare
printf '%s' "${ssl_cert_b64}" | base64 -d > /etc/ssl/cloudflare/top.pem
printf '%s' "${ssl_key_b64}" | base64 -d > /etc/ssl/cloudflare/top.key
chown "$APP_USER:$APP_USER" /etc/ssl/cloudflare/top.pem /etc/ssl/cloudflare/top.key
chmod 644 /etc/ssl/cloudflare/top.pem
chmod 600 /etc/ssl/cloudflare/top.key

# Cria e inicia o servico systemd do Gunicorn
cat <<EOF > /etc/systemd/system/jogoteca.service
[Unit]
Description=Jogoteca Flask App (Gunicorn)
After=network.target mysql.service
Requires=mysql.service

[Service]
Type=simple
User=$APP_USER
Group=$APP_USER
WorkingDirectory=$APP_DIR
ExecStart=$APP_DIR/.venv/bin/gunicorn jogoteca:app --bind 0.0.0.0:443 --certfile /etc/ssl/cloudflare/top.pem --keyfile /etc/ssl/cloudflare/top.key
AmbientCapabilities=CAP_NET_BIND_SERVICE
CapabilityBoundingSet=CAP_NET_BIND_SERVICE
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now jogoteca.service
