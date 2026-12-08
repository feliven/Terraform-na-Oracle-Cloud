#!/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

APP_USER="ubuntu"
APP_HOME="/home/ubuntu"
REPO_URL="https://github.com/feliven/Angular-Supabase-refinando-aplicacao-com-SSR.git"
REPO_DIR="$APP_HOME/Angular-Supabase-refinando-aplicacao-com-SSR"
APP_DIR="/var/www/deleite"
DOMAIN="deleite.felipeventura.top"
PM2_APP_NAME="ssr_deleite"
SSR_PORT="4000"

# Configura swap de 4 GB (necessario para o build Angular em VM com 1 GB de RAM)
swapoff -a || true
rm -f /swapfile
fallocate -l 4G /swapfile
chmod 600 /swapfile
mkswap /swapfile
swapon /swapfile
sed -i '/swapfile/d' /etc/fstab
echo '/swapfile none swap sw 0 0' >> /etc/fstab
sysctl -w vm.swappiness=10
mkdir -p /etc/sysctl.d
echo 'vm.swappiness=10' > /etc/sysctl.d/99-swappiness.conf

# Libera portas HTTP (80) e HTTPS (443) no firewall local
iptables -I INPUT 1 -m state --state NEW -p tcp --dport 80 -j ACCEPT
iptables -I INPUT 1 -m state --state NEW -p tcp --dport 443 -j ACCEPT
mkdir -p /etc/iptables
netfilter-persistent save || iptables-save > /etc/iptables/rules.v4

# Atualiza pacotes e instala dependencias
apt-get update
apt-get upgrade -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold"
apt-get install -y \
  ca-certificates \
  curl \
  gnupg \
  git \
  nginx

# Instala Node.js v24 via pacote do sistema (NodeSource) e PM2 global
curl -fsSL https://deb.nodesource.com/setup_24.x | bash -
apt-get install -y nodejs
npm install -g pm2

# Clona o repositorio na home do usuario padrao
if [ ! -d "$REPO_DIR" ]; then
  git clone "$REPO_URL" "$REPO_DIR"
fi

# Grava o .env vindo do Terraform antes do build
printf '%s' "${env_file_b64}" | base64 -d > "$REPO_DIR/.env"
chmod 600 "$REPO_DIR/.env"

# Instala dependencias e gera o build SSR
cd "$REPO_DIR"
if [ -f package-lock.json ]; then
  npm ci
else
  npm install
fi
NODE_OPTIONS="--max-old-space-size=2048" npm run build

# Move/copia o build gerado para /var/www/deleite
DIST_DIR="$REPO_DIR/dist/deleite"
if [ ! -f "$DIST_DIR/server/server.mjs" ]; then
  DETECTED_SERVER=$(find "$REPO_DIR/dist" -maxdepth 3 -type f -name "server.mjs" | head -n 1 || true)
  if [ -z "$DETECTED_SERVER" ]; then
    echo "Erro: server/server.mjs nao encontrado em $REPO_DIR/dist" >&2
    exit 1
  fi
  DIST_DIR=$(dirname "$(dirname "$DETECTED_SERVER")")
fi

rm -rf "$APP_DIR"
mkdir -p /var/www
cp -a "$DIST_DIR" "$APP_DIR"
cp "$REPO_DIR/.env" "$APP_DIR/.env"

# Descobre o IP publico da VM para allowedHosts (Angular SSR) e Nginx
PUBLIC_IP=$(curl -fsS --retry 5 --retry-delay 2 https://api.ipify.org || curl -fsS --retry 5 --retry-delay 2 https://ifconfig.me || true)
if [ -n "$PUBLIC_IP" ]; then
  ALLOWED_HOSTS="$PUBLIC_IP,$DOMAIN"
  NGINX_SERVER_NAMES="$PUBLIC_IP $DOMAIN"
else
  ALLOWED_HOSTS="$DOMAIN"
  NGINX_SERVER_NAMES="$DOMAIN"
fi

# Cria configuracao do PM2 com NG_ALLOWED_HOSTS e porta 4000
cat <<EOF > "$APP_DIR/ecosystem.config.js"
module.exports = {
  apps: [{
    name: '$PM2_APP_NAME',
    script: 'server/server.mjs',
    cwd: '$APP_DIR',
    node_args: '--env-file=.env',
    env: {
      NODE_ENV: 'production',
      PORT: '$SSR_PORT',
      NG_ALLOWED_HOSTS: '$ALLOWED_HOSTS'
    }
  }]
};
EOF

chown -R "$APP_USER:$APP_USER" "$REPO_DIR"
chown -R "$APP_USER:www-data" "$APP_DIR"
chmod 600 "$REPO_DIR/.env" "$APP_DIR/.env"

# Inicia com PM2, salva lista de processos e configura inicializacao no boot via systemd
sudo -u "$APP_USER" -H bash -lc "cd '$APP_DIR' && pm2 start ecosystem.config.js && pm2 save && pm2 kill"
pm2 startup systemd -u "$APP_USER" --hp "$APP_HOME"
systemctl restart "pm2-$APP_USER"

# Grava os certificados SSL da Cloudflare vindos do Terraform
mkdir -p /etc/ssl/cloudflare
printf '%s' "${ssl_cert_b64}" | base64 -d > /etc/ssl/cloudflare/top.pem
printf '%s' "${ssl_key_b64}" | base64 -d > /etc/ssl/cloudflare/top.key
chown root:root /etc/ssl/cloudflare/top.pem /etc/ssl/cloudflare/top.key
chmod 644 /etc/ssl/cloudflare/top.pem
chmod 600 /etc/ssl/cloudflare/top.key

# Configura proxy reverso Nginx (HTTP 80 + HTTPS 443 com certificado Cloudflare)
cat <<EOF > /etc/nginx/sites-available/deleite
server {
    listen 80 default_server;
    server_name $NGINX_SERVER_NAMES;

    location / {
        proxy_pass http://127.0.0.1:$SSR_PORT;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_cache_bypass \$http_upgrade;
    }
}

server {
    listen 443 ssl default_server;
    server_name $NGINX_SERVER_NAMES;

    ssl_certificate /etc/ssl/cloudflare/top.pem;
    ssl_certificate_key /etc/ssl/cloudflare/top.key;

    location / {
        proxy_pass http://127.0.0.1:$SSR_PORT;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_cache_bypass \$http_upgrade;
    }
}
EOF

rm -f /etc/nginx/sites-enabled/default
ln -sf /etc/nginx/sites-available/deleite /etc/nginx/sites-enabled/deleite
nginx -t
systemctl enable --now nginx
systemctl reload nginx
