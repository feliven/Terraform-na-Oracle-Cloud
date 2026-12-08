#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

SSH_KEY="/Users/feliven/Documents/oci.key"
SSH_USER="ubuntu"

if [ ! -f "$SSH_KEY" ]; then
  echo "Chave SSH nao encontrada em: $SSH_KEY" >&2
  exit 1
fi

PUBLIC_IP=$(./obter_ip_vm.sh)

echo "Consultando $SSH_USER@$PUBLIC_IP..."
ssh -T -i "$SSH_KEY" -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new "$SSH_USER@$PUBLIC_IP" 'bash -s' <<'EOF'
  echo "=== cloud-init ==="
  cloud-init status || true
  echo ""
  echo "=== postgresql.service ==="
  POSTGRES_OK=true
  if ! sudo systemctl status postgresql --no-pager; then
    POSTGRES_OK=false
  fi
  echo ""
  echo "=== springbootapp.service ==="
  SPRING_OK=true
  if ! sudo systemctl status springbootapp --no-pager; then
    SPRING_OK=false
  fi
  echo ""
  echo "=== nginx.service ==="
  NGINX_OK=true
  if ! sudo systemctl status nginx --no-pager; then
    NGINX_OK=false
  fi
  if [ "$POSTGRES_OK" = false ] || [ "$SPRING_OK" = false ] || [ "$NGINX_OK" = false ]; then
    echo ""
    echo "=== ultimas linhas de /var/log/cloud-init-output.log ==="
    sudo sed '/^Generating public\/private rsa key pair/,$d' /var/log/cloud-init-output.log | tail -n 10 || true
  fi
EOF
